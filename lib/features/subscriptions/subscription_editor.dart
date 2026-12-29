import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/db/database.dart';
import '../../core/money.dart';
import '../expenses/category_picker.dart';
import 'amount_field.dart';
import 'subscription_reminders.dart';
import 'subscription_repository.dart';
import 'subscriptions_screen.dart';

/// Ajoute un abonnement (à partir de [month]), ou modifie [editing].
Future<void> showSubscriptionEditor(
  BuildContext context, {
  required DateTime month,
  SubscriptionLine? editing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Cozy.inkDeep.withValues(alpha: 0.45),
    builder: (_) => SubscriptionEditor(month: month, editing: editing),
  );
}

class SubscriptionEditor extends ConsumerStatefulWidget {
  const SubscriptionEditor({super.key, required this.month, this.editing});

  final DateTime month;
  final SubscriptionLine? editing;

  @override
  ConsumerState<SubscriptionEditor> createState() => _SubscriptionEditorState();
}

class _SubscriptionEditorState extends ConsumerState<SubscriptionEditor> {
  late final _name = TextEditingController(
    text: widget.editing?.subscription.name ?? '',
  );
  late final _price = TextEditingController(
    text: widget.editing == null
        ? ''
        : centsToInput(widget.editing!.amountCents),
  );
  late int _day =
      widget.editing?.subscription.dayOfMonth ??
      (widget.month == monthOf(DateTime.now()) ? DateTime.now().day : 1);

  /// La catégorie choisie à la main ; sinon, celle devinée d'après le nom.
  Category? _picked;
  Category? _guessed;
  String? _nameError;
  String? _priceError;
  bool _busy = false;

  bool get _isNew => widget.editing == null;
  Category? get _category => _picked ?? _guessed;

  @override
  void initState() {
    super.initState();
    _picked = widget.editing?.category;
    if (_isNew) _guess();
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _guess() async {
    final guessed = await ref
        .read(expenseRepositoryProvider)
        .guessCategory(_name.text);
    if (mounted) setState(() => _guessed = guessed);
  }

  @override
  Widget build(BuildContext context) {
    final category = _category;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Material(
        color: Cozy.background,
        borderRadius: BorderRadius.circular(32),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isNew ? 'Nouvel abonnement' : 'Modifier l’abonnement',
                style: fraunces(22),
              ),
              const SizedBox(height: 14),
              _Label('Nom'),
              TextField(
                controller: _name,
                autofocus: _isNew,
                maxLength: 40,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) {
                  if (_nameError != null) setState(() => _nameError = null);
                  if (_picked == null) _guess();
                },
                style: nunito(16, weight: 700),
                decoration: cozyInputDecoration(
                  hint: 'ex. Netflix',
                  error: _nameError,
                ),
              ),
              const SizedBox(height: 12),
              _Label(
                _isNew ? 'Prix par mois' : 'Prix (${monthLabel(widget.month)})',
              ),
              EurosField(controller: _price, error: _priceError),
              const SizedBox(height: 12),
              _Label('Prélevé le $_day de chaque mois'),
              _DayGrid(day: _day, onChanged: (d) => setState(() => _day = d)),
              const SizedBox(height: 12),
              const _Label('Catégorie'),
              Material(
                color: Cozy.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Cozy.inputBorder),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: _pickCategory,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        if (category != null) ...[
                          Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              color: Color(category.color),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Text(
                            category?.name ?? '…',
                            style: nunito(16, weight: 700),
                          ),
                        ),
                        const Icon(
                          Icons.expand_more_rounded,
                          color: Cozy.muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  if (!_isNew)
                    TextButton.icon(
                      onPressed: _busy ? null : _archive,
                      icon: const Icon(Icons.inventory_2_outlined),
                      label: const Text('Archiver'),
                      style: TextButton.styleFrom(
                        foregroundColor: Cozy.muted,
                        textStyle: nunito(15, weight: 800),
                      ),
                    ),
                  const Spacer(),
                  FilledButton(
                    onPressed: _busy || category == null ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: Cozy.sage,
                      foregroundColor: Cozy.onSage,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      textStyle: nunito(15, weight: 800),
                    ),
                    child: Text(_isNew ? 'Ajouter' : 'Enregistrer'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickCategory() async {
    final picked = await showCategoryPicker(
      context,
      currentId: _category?.id,
      hint:
          'La dépense ajoutée en cochant l’abonnement ira dans cette '
          'catégorie.',
    );
    if (picked != null && mounted) setState(() => _picked = picked);
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final cents = parseEurosText(_price.text);
    setState(() {
      _nameError = name.isEmpty ? 'Donne un nom à l’abonnement.' : null;
      _priceError = cents == null || cents == 0
          ? 'Indique un prix, par exemple 9,99.'
          : null;
    });
    final category = _category;
    if (_nameError != null || _priceError != null || category == null) return;
    setState(() => _busy = true);
    final repo = ref.read(subscriptionRepositoryProvider);
    final editing = widget.editing;
    if (editing == null) {
      await repo.add(
        name: name,
        amountCents: cents!,
        dayOfMonth: _day,
        categoryId: category.id,
        fromMonth: widget.month,
      );
      // Les rappels du lendemain ont besoin de l'autorisation (Android 13+).
      await ref.read(subscriptionRemindersProvider).requestPermission();
    } else {
      final id = editing.subscription.id;
      await repo.update(
        id,
        name: name,
        dayOfMonth: _day,
        categoryId: category.id,
      );
      if (cents != editing.amountCents) {
        await repo.setPrice(id, widget.month, cents!);
      }
    }
    if (mounted) Navigator.of(context).pop();
  }

  /// Fin d'abonnement : le mois affiché est le dernier.
  Future<void> _archive() async {
    final editing = widget.editing!;
    final label = monthLabel(widget.month);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Cozy.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Cozy.radiusItem),
        ),
        title: Text(
          'Archiver « ${editing.subscription.name} » ?',
          style: nunito(18, weight: 800),
        ),
        content: Text(
          '$label sera son dernier mois. Il passera dans « Terminés », en '
          'bas de la page, d’où tu pourras le réactiver ou le supprimer.',
          style: nunito(14, weight: 600),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: Cozy.muted),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Cozy.sage,
              foregroundColor: Cozy.onSage,
            ),
            child: const Text('Archiver'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await ref
        .read(subscriptionRepositoryProvider)
        .archive(editing.subscription.id, widget.month);
    if (mounted) Navigator.of(context).pop();
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 6),
    child: Text(text, style: nunito(13, weight: 800, color: Cozy.muted)),
  );
}

/// Le jour du prélèvement : une petite grille de 1 à 31, comme un
/// calendrier. Les jours 29 à 31 tombent le dernier jour des mois courts.
class _DayGrid extends StatelessWidget {
  const _DayGrid({required this.day, required this.onChanged});

  final int day;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Cozy.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Cozy.inputBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.maxWidth / 7;
          return Wrap(
            children: [
              for (var d = 1; d <= 31; d++)
                SizedBox.square(
                  dimension: size,
                  child: Center(
                    child: Semantics(
                      button: true,
                      selected: d == day,
                      label: 'Le $d',
                      excludeSemantics: true,
                      child: InkResponse(
                        onTap: () => onChanged(d),
                        radius: size / 2,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 140),
                          width: size - 6,
                          height: size - 6,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: d == day ? Cozy.sage : Colors.transparent,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '$d',
                            style: nunito(
                              14,
                              weight: d == day ? 800 : 700,
                              color: d == day ? Cozy.onSage : Cozy.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
