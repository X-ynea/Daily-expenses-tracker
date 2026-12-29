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
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Label(
                          _isNew
                              ? 'Prix par mois'
                              : 'Prix (${monthLabel(widget.month)})',
                        ),
                        EurosField(controller: _price, error: _priceError),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _Label('Prélevé le'),
                        _DayPicker(
                          day: _day,
                          onChanged: (d) => setState(() => _day = d),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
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
                      onPressed: _busy ? null : _stop,
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Supprimer'),
                      style: TextButton.styleFrom(
                        foregroundColor: Cozy.danger,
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

  Future<void> _stop() async {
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
          'Supprimer « ${editing.subscription.name} » ?',
          style: nunito(18, weight: 800),
        ),
        content: Text(
          'Il n’apparaîtra plus à partir de $label. Les mois d’avant déjà '
          'cochés restent dans le calendrier.',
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
              backgroundColor: Cozy.danger,
              foregroundColor: Cozy.surface,
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final repo = ref.read(subscriptionRepositoryProvider);
    // Coché ce mois-ci : la dépense du mois part avec l'abonnement.
    if (editing.paid) {
      await repo.setPaid(editing.subscription.id, widget.month, false);
    }
    await repo.stop(editing.subscription.id, widget.month);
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

/// Le jour du mois, de 1 à 31.
class _DayPicker extends StatelessWidget {
  const _DayPicker({required this.day, required this.onChanged});

  final int day;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int>(
      initialValue: day,
      isExpanded: true,
      menuMaxHeight: 320,
      borderRadius: BorderRadius.circular(16),
      dropdownColor: Cozy.surface,
      style: nunito(16, weight: 800),
      icon: const Icon(Icons.expand_more_rounded, color: Cozy.muted),
      decoration: cozyInputDecoration(),
      items: [
        for (var d = 1; d <= 31; d++)
          DropdownMenuItem(value: d, child: Text('$d du mois')),
      ],
      onChanged: (d) {
        if (d != null) onChanged(d);
      },
    );
  }
}
