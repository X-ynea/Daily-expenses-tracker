import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/db/database.dart';
import '../../core/money.dart';
import '../../core/smiley_scale.dart';
import '../../core/widgets/smiley.dart';
import '../expenses/delete_expense.dart';
import '../expenses/category_picker.dart';
import '../expenses/expense_repository.dart';

/// Ouvre l'ajout rapide en bas de l'écran ; avec [editing], le même panneau
/// sert à modifier une dépense existante.
Future<void> showQuickAdd(
  BuildContext context, {
  ExpenseEntry? editing,
  DateTime? day,
}) {
  HapticFeedback.lightImpact();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: Cozy.inkDeep.withValues(alpha: 0.45),
    builder: (_) => QuickAddPanel(editing: editing, day: day),
  );
}

/// Le panneau d'ajout : montant (pavé numérique), raison, catégorie devinée.
/// Il sert aussi à la popup du widget d'écran d'accueil.
class QuickAddPanel extends ConsumerStatefulWidget {
  const QuickAddPanel({
    super.key,
    this.onDone,
    this.onClose,
    this.editing,
    this.day,
  });

  /// Appelé après l'enregistrement ; par défaut, ferme le panneau.
  final VoidCallback? onDone;

  /// Appelé par la croix ; par défaut, ferme le panneau.
  final VoidCallback? onClose;

  /// La dépense à modifier, ou null pour en ajouter une.
  final ExpenseEntry? editing;

  /// Le jour proposé pour une nouvelle dépense (par défaut, aujourd'hui).
  final DateTime? day;

  @override
  ConsumerState<QuickAddPanel> createState() => _QuickAddPanelState();
}

class _QuickAddPanelState extends ConsumerState<QuickAddPanel> {
  static const _fallbackSuggestions = ['Café', 'Courses', 'Déjeuner', 'Métro'];

  final _reason = TextEditingController();
  String _amount = '';
  List<String> _suggestions = _fallbackSuggestions;
  Category? _guessed;

  /// Catégorie choisie à la main dans ce panneau (prioritaire).
  Category? _picked;
  bool _saving = false;
  Timer? _debounce;

  /// Le jour de la dépense (on garde l'heure : celle d'origine, ou maintenant).
  late DateTime _day = startOfDay(
    widget.editing?.expense.createdAt ?? widget.day ?? DateTime.now(),
  );

  @override
  void initState() {
    super.initState();
    final editing = widget.editing;
    if (editing != null) {
      _amount = centsToInput(editing.expense.amountCents);
      _reason.text = editing.expense.reason;
    }
    _reason.addListener(_onReasonChanged);
    _loadSuggestions();
    _onReasonChanged();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _loadSuggestions() async {
    final recent = await ref.read(expenseRepositoryProvider).recentReasons();
    if (!mounted || recent.isEmpty) return;
    setState(() {
      _suggestions = [
        ...recent,
        ..._fallbackSuggestions.where(
          (s) => !recent.any((r) => r.toLowerCase() == s.toLowerCase()),
        ),
      ].take(4).toList();
    });
  }

  void _onReasonChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 150), () async {
      final category = await ref
          .read(expenseRepositoryProvider)
          .guessCategory(_reason.text);
      if (mounted) setState(() => _guessed = category);
    });
  }

  /// La catégorie affichée : choisie ici, sinon celle de la dépense modifiée
  /// (tant qu'elle reste valable), sinon celle devinée.
  Category? get _shownCategory {
    if (_picked != null) return _picked;
    final editing = widget.editing;
    if (editing != null &&
        (editing.expense.categorySource == 'manual' ||
            _reason.text.trim() == editing.expense.reason)) {
      return editing.category;
    }
    return _guessed;
  }

  bool get _isManual =>
      _picked != null || widget.editing?.expense.categorySource == 'manual';

  Future<void> _pickCategory() async {
    final picked = await showCategoryPicker(
      context,
      currentId: _shownCategory?.id,
    );
    if (picked != null && mounted) setState(() => _picked = picked);
  }

  Future<void> _pickDay() async {
    final today = startOfDay(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _day.isAfter(today) ? today : _day,
      firstDate: DateTime(2020),
      lastDate: today,
      helpText: 'Jour de la dépense',
    );
    if (picked != null && mounted) setState(() => _day = startOfDay(picked));
  }

  String get _dayLabel {
    final today = startOfDay(DateTime.now());
    if (_day == today) return "Aujourd'hui";
    if (_day == DateTime(today.year, today.month, today.day - 1)) return 'Hier';
    return toBeginningOfSentenceCase(
      DateFormat(
        _day.year == today.year ? 'EEE d MMMM' : 'd MMM y',
        'fr_FR',
      ).format(_day),
    );
  }

  /// Supprime la dépense modifiée ; « Annuler » reste proposé un moment.
  Future<void> _delete() async {
    final editing = widget.editing;
    if (editing == null || _saving) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(expenseRepositoryProvider);
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop();
    await deleteExpenseWithUndo(messenger, repo, editing.expense.id);
  }

  Future<void> _save() async {
    final cents = parseAmountInput(_amount);
    if (cents == 0 || _saving) return;
    setState(() => _saving = true);
    final repo = ref.read(expenseRepositoryProvider);
    final editing = widget.editing;
    if (editing != null) {
      await repo.updateExpense(
        editing.expense.id,
        amountCents: cents,
        reason: _reason.text,
        categoryId: _picked?.id,
        day: _day == startOfDay(editing.expense.createdAt) ? null : _day,
      );
    } else {
      final now = DateTime.now();
      await repo.addExpense(
        amountCents: cents,
        reason: _reason.text,
        categoryId: _picked?.id,
        at: _day == startOfDay(now) ? now : atDay(_day, now),
      );
    }
    HapticFeedback.mediumImpact();
    if (!mounted) return;
    if (widget.onDone != null) {
      widget.onDone!();
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cents = parseAmountInput(_amount);
    final thresholds = currentExpenseThresholds(ref);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottomInset),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Cozy.background,
          borderRadius: BorderRadius.circular(32),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.editing == null
                          ? 'Nouvelle dépense'
                          : 'Modifier la dépense',
                      style: fraunces(22),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fermer',
                    onPressed:
                        widget.onClose ??
                        () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                    style: IconButton.styleFrom(
                      backgroundColor: Cozy.card,
                      foregroundColor: Cozy.ink,
                      fixedSize: const Size(44, 44),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Smiley(mood: moodFor(cents, thresholds), size: 52),
                  const SizedBox(width: 14),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${_amount.isEmpty ? '0' : _amount} €',
                        style: fraunces(
                          44,
                          color: _amount.isEmpty ? Cozy.disabled : Cozy.ink,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Center(
                child: Semantics(
                  button: true,
                  label: 'Jour : $_dayLabel, toucher pour changer',
                  excludeSemantics: true,
                  child: TextButton.icon(
                    onPressed: _pickDay,
                    icon: const Icon(Icons.event_rounded, size: 18),
                    label: Text(_dayLabel),
                    style: TextButton.styleFrom(
                      foregroundColor: Cozy.muted,
                      textStyle: nunito(14, weight: 800),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text('Raison', style: nunito(13, weight: 800, color: Cozy.muted)),
              const SizedBox(height: 6),
              TextField(
                controller: _reason,
                textCapitalization: TextCapitalization.sentences,
                style: nunito(16, weight: 700),
                decoration: InputDecoration(
                  hintText: 'Café, courses, cadeau…',
                  hintStyle: nunito(16, color: Cozy.muted),
                  filled: true,
                  fillColor: Cozy.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: Cozy.inputBorder,
                      width: 2,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Cozy.caramel, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final s in _suggestions)
                    ActionChip(
                      label: Text(s, style: nunito(13, weight: 700)),
                      onPressed: () => _reason.text = s,
                      backgroundColor: Cozy.card,
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isManual ? 'Catégorie' : 'Catégorie détectée',
                      style: nunito(13, color: Cozy.muted),
                    ),
                  ),
                  if (_shownCategory case final category?)
                    Semantics(
                      button: true,
                      label: 'Catégorie ${category.name}, toucher pour changer',
                      excludeSemantics: true,
                      child: Material(
                        color: Cozy.surface,
                        elevation: 1,
                        shadowColor: Cozy.ink.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: _pickCategory,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: Color(category.color),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  category.name,
                                  style: nunito(13, weight: 800),
                                ),
                                const Icon(
                                  Icons.expand_more_rounded,
                                  size: 18,
                                  color: Cozy.ink,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              _NumPad(
                onKey: (k) => setState(() => _amount = applyKey(_amount, k)),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  if (widget.editing != null) ...[
                    OutlinedButton.icon(
                      onPressed: _saving ? null : _delete,
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Supprimer'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Cozy.danger,
                        side: const BorderSide(color: Cozy.danger, width: 1.5),
                        minimumSize: const Size(0, 54),
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        shape: const StadiumBorder(),
                        textStyle: nunito(16, weight: 800),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: cents == 0 || _saving ? null : _save,
                      style: FilledButton.styleFrom(
                        backgroundColor: Cozy.sage,
                        foregroundColor: Cozy.onSage,
                        disabledBackgroundColor: Cozy.card,
                        disabledForegroundColor: Cozy.muted,
                        minimumSize: const Size.fromHeight(54),
                        shape: const StadiumBorder(),
                        textStyle: nunito(17, weight: 800),
                      ),
                      child: Text(
                        widget.editing == null ? 'Ajouter' : 'Enregistrer',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NumPad extends StatelessWidget {
  const _NumPad({required this.onKey});

  final ValueChanged<String> onKey;

  static const _keys = [
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
    ',',
    '0',
    'del',
  ];

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 2.1,
      children: [
        for (final k in _keys)
          Material(
            color: Cozy.surface,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                HapticFeedback.selectionClick();
                onKey(k);
              },
              child: Center(
                child: k == 'del'
                    ? const Icon(
                        Icons.backspace_outlined,
                        color: Cozy.ink,
                        semanticLabel: 'Effacer',
                      )
                    : Text(k, style: nunito(22, weight: 700)),
              ),
            ),
          ),
      ],
    );
  }
}
