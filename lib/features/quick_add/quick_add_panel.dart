import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/db/database.dart';
import '../../core/money.dart';
import '../../core/smiley_scale.dart';
import '../../core/widgets/smiley.dart';

/// Ouvre l'ajout rapide en bas de l'écran.
Future<void> showQuickAdd(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: Cozy.inkDeep.withValues(alpha: 0.45),
    builder: (_) => const QuickAddPanel(),
  );
}

/// Le panneau d'ajout : montant (pavé numérique), raison, catégorie devinée.
/// Il sera réutilisé tel quel par la popup du widget (étape 6).
class QuickAddPanel extends ConsumerStatefulWidget {
  const QuickAddPanel({super.key, this.onDone});

  /// Appelé après l'ajout ; par défaut, ferme le panneau.
  final VoidCallback? onDone;

  @override
  ConsumerState<QuickAddPanel> createState() => _QuickAddPanelState();
}

class _QuickAddPanelState extends ConsumerState<QuickAddPanel> {
  static const _fallbackSuggestions = ['Café', 'Courses', 'Déjeuner', 'Métro'];

  final _reason = TextEditingController();
  String _amount = '';
  List<String> _suggestions = _fallbackSuggestions;
  Category? _guessed;
  bool _saving = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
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

  Future<void> _save() async {
    final cents = parseAmountInput(_amount);
    if (cents == 0 || _saving) return;
    setState(() => _saving = true);
    await ref
        .read(expenseRepositoryProvider)
        .addExpense(amountCents: cents, reason: _reason.text);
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
                    child: Text('Nouvelle dépense', style: fraunces(22)),
                  ),
                  IconButton(
                    tooltip: 'Fermer',
                    onPressed: () => Navigator.of(context).maybePop(),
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
              const SizedBox(height: 14),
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
                      'Catégorie détectée',
                      style: nunito(13, color: Cozy.muted),
                    ),
                  ),
                  if (_guessed != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Cozy.surface,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: Cozy.softShadow(0.10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: Color(_guessed!.color),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(_guessed!.name, style: nunito(13, weight: 800)),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              _NumPad(
                onKey: (k) => setState(() => _amount = applyKey(_amount, k)),
              ),
              const SizedBox(height: 14),
              FilledButton(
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
                child: const Text('Ajouter'),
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
              onTap: () => onKey(k),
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
