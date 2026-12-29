import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/db/database.dart';
import '../../core/money.dart';
import '../../core/widgets/page_header.dart';
import 'subscription_editor.dart';
import 'subscription_repository.dart';
import 'amount_field.dart';

String monthLabel(DateTime month) =>
    toBeginningOfSentenceCase(DateFormat('MMMM y', 'fr_FR').format(month));

/// Abonnements : ceux du mois, leur prix, et une case à cocher. Cocher
/// ajoute la dépense au calendrier, au jour du prélèvement.
class SubscriptionsScreen extends ConsumerWidget {
  const SubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(subscriptionsMonthProvider);
    final lines = ref.watch(subscriptionMonthProvider(month)).value ?? const [];
    final nav = ref.read(subscriptionsMonthProvider.notifier);
    final isCurrent = month == monthOf(DateTime.now());

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
        children: [
          const PageHeader(title: 'Abonnements'),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: isCurrent ? null : () => nav.show(DateTime.now()),
                  child: Text(
                    monthLabel(month),
                    style: nunito(17, weight: 800),
                  ),
                ),
              ),
              RoundIconButton(
                icon: Icons.chevron_left_rounded,
                tooltip: 'Mois précédent',
                onPressed: () => nav.shift(-1),
              ),
              const SizedBox(width: 8),
              RoundIconButton(
                icon: Icons.chevron_right_rounded,
                tooltip: 'Mois suivant',
                onPressed: () => nav.shift(1),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _Summary(lines: lines),
          const SizedBox(height: 14),
          if (lines.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Aucun abonnement ce mois-ci.\nAjoute Netflix, ton forfait, '
                'ta salle de sport… et coche-les une fois prélevés.',
                textAlign: TextAlign.center,
                style: nunito(14, weight: 600, color: Cozy.muted),
              ),
            ),
          for (final line in lines) ...[
            _SubscriptionRow(line: line),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 4),
          Align(
            child: TextButton.icon(
              onPressed: () => showSubscriptionEditor(context, month: month),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Ajouter un abonnement'),
              style: TextButton.styleFrom(
                foregroundColor: Cozy.sage,
                textStyle: nunito(15, weight: 800),
              ),
            ),
          ),
          _ArchivedSection(month: month),
        ],
      ),
    );
  }
}

/// En bas de page, repliable : les abonnements terminés, à réactiver ou à
/// supprimer pour de bon.
class _ArchivedSection extends ConsumerStatefulWidget {
  const _ArchivedSection({required this.month});

  final DateTime month;

  @override
  ConsumerState<_ArchivedSection> createState() => _ArchivedSectionState();
}

class _ArchivedSectionState extends ConsumerState<_ArchivedSection> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final archived =
        ref.watch(archivedSubscriptionsProvider(widget.month)).value ??
        const [];
    if (archived.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Material(
        color: Cozy.card,
        borderRadius: BorderRadius.circular(Cozy.radiusItem),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            InkWell(
              onTap: () => setState(() => _open = !_open),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
                child: Row(
                  children: [
                    const Icon(
                      Icons.inventory_2_outlined,
                      color: Cozy.muted,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Terminés (${archived.length})',
                        style: nunito(15, weight: 800, color: Cozy.muted),
                      ),
                    ),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: const Icon(
                        Icons.expand_more_rounded,
                        color: Cozy.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: _open
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                      child: Column(
                        children: [
                          for (final (sub, category) in archived)
                            _ArchivedRow(subscription: sub, category: category),
                        ],
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArchivedRow extends ConsumerWidget {
  const _ArchivedRow({required this.subscription, required this.category});

  final Subscription subscription;
  final Category category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lastMonth = addMonths(subscription.endMonth!, -1);
    final until = DateFormat('MMMM y', 'fr_FR').format(lastMonth);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Material(
        color: Cozy.surface.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: Color(category.color),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subscription.name,
                      style: nunito(15, weight: 800, color: Cozy.muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'jusqu’en $until · ${formatEuros(subscription.amountCents)}',
                      style: nunito(12, weight: 600, color: Cozy.muted),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Réactiver ${subscription.name}',
                icon: const Icon(Icons.unarchive_outlined),
                color: Cozy.sage,
                onPressed: () => ref
                    .read(subscriptionRepositoryProvider)
                    .reactivate(subscription.id),
              ),
              IconButton(
                tooltip: 'Supprimer ${subscription.name}',
                icon: const Icon(Icons.delete_outline_rounded),
                color: Cozy.danger,
                onPressed: () => _delete(context, ref),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Cozy.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Cozy.radiusItem),
        ),
        title: Text(
          'Supprimer « ${subscription.name} » ?',
          style: nunito(18, weight: 800),
        ),
        content: Text(
          'Il disparaît de tous les mois. Les dépenses déjà ajoutées au '
          'calendrier restent.',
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
    if (ok == true) {
      await ref.read(subscriptionRepositoryProvider).delete(subscription.id);
    }
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.lines});

  final List<SubscriptionLine> lines;

  @override
  Widget build(BuildContext context) {
    final total = lines.fold<int>(0, (a, l) => a + l.amountCents);
    final paid = lines
        .where((l) => l.paid)
        .fold<int>(0, (a, l) => a + l.amountCents);
    final count = lines.where((l) => l.paid).length;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      decoration: BoxDecoration(
        color: Cozy.card,
        borderRadius: BorderRadius.circular(Cozy.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total du mois',
            style: nunito(13, weight: 700, color: Cozy.muted),
          ),
          Text(formatEuros(total), style: fraunces(36)),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : paid / total,
              minHeight: 10,
              color: Cozy.sage,
              backgroundColor: Cozy.surface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            lines.isEmpty
                ? 'Rien à prélever.'
                : '$count sur ${lines.length} prélevé${count > 1 ? 's' : ''} · '
                      'reste ${formatEuros(total - paid)}',
            style: nunito(13, weight: 700, color: Cozy.muted),
          ),
        ],
      ),
    );
  }
}

class _SubscriptionRow extends ConsumerWidget {
  const _SubscriptionRow({required this.line});

  final SubscriptionLine line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sub = line.subscription;
    final repo = ref.read(subscriptionRepositoryProvider);
    final day = DateFormat('d MMM', 'fr_FR').format(line.due);
    return Material(
      color: Cozy.surface,
      borderRadius: BorderRadius.circular(Cozy.radiusItem),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () =>
            showSubscriptionEditor(context, month: line.month, editing: line),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          child: Row(
            children: [
              _PaidBox(
                name: sub.name,
                paid: line.paid,
                onChanged: (paid) {
                  HapticFeedback.selectionClick();
                  repo.setPaid(sub.id, line.month, paid);
                },
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sub.name,
                      style: nunito(16, weight: 800),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          'le $day · ',
                          style: nunito(13, weight: 600, color: Cozy.muted),
                        ),
                        Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: Color(line.category.color),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            line.category.name,
                            style: nunito(13, weight: 600, color: Cozy.muted),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _PriceButton(line: line),
            ],
          ),
        ),
      ),
    );
  }
}

/// La case à cocher : ronde, vert sauge une fois prélevé.
class _PaidBox extends StatelessWidget {
  const _PaidBox({
    required this.name,
    required this.paid,
    required this.onChanged,
  });

  final String name;
  final bool paid;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Prélevé : $name',
      checked: paid,
      button: true,
      excludeSemantics: true,
      child: InkResponse(
        onTap: () => onChanged(!paid),
        radius: 26,
        child: SizedBox.square(
          dimension: 44,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: paid ? Cozy.sage : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: paid ? Cozy.sage : Cozy.disabled,
                  width: 2,
                ),
              ),
              child: paid
                  ? const Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: Cozy.onSage,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// Le prix du mois, modifiable d'un toucher ; l'ancien prix barré en
/// dessous s'il a changé depuis le mois dernier.
class _PriceButton extends ConsumerWidget {
  const _PriceButton({required this.line});

  final SubscriptionLine line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final previous = line.previousCents;
    return Semantics(
      button: true,
      label:
          'Prix de ${line.subscription.name} : '
          '${formatEuros(line.amountCents)}, toucher pour modifier',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _editPrice(context, ref),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatEuros(line.amountCents),
                style: nunito(16, weight: 800),
              ),
              if (previous != null)
                Text(
                  formatEuros(previous),
                  style: nunito(
                    12,
                    weight: 700,
                    color: Cozy.muted,
                  ).copyWith(decoration: TextDecoration.lineThrough),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editPrice(BuildContext context, WidgetRef ref) async {
    final cents = await showDialog<int>(
      context: context,
      builder: (_) => _PriceDialog(line: line),
    );
    if (cents == null) return;
    await ref
        .read(subscriptionRepositoryProvider)
        .setPrice(line.subscription.id, line.month, cents);
  }
}

class _PriceDialog extends StatefulWidget {
  const _PriceDialog({required this.line});

  final SubscriptionLine line;

  @override
  State<_PriceDialog> createState() => _PriceDialogState();
}

class _PriceDialogState extends State<_PriceDialog> {
  late final _controller = TextEditingController(
    text: centsToInput(widget.line.amountCents),
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final cents = parseEurosText(_controller.text);
    if (cents == null || cents == 0) {
      setState(() => _error = 'Indique un prix, par exemple 9,99.');
      return;
    }
    Navigator.of(context).pop(cents);
  }

  @override
  Widget build(BuildContext context) {
    final month = widget.line.month;
    final ongoing = !month.isBefore(monthOf(DateTime.now()));
    final label = monthLabel(month);
    return AlertDialog(
      backgroundColor: Cozy.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Cozy.radiusItem),
      ),
      title: Text(
        'Prix de ${widget.line.subscription.name}',
        style: nunito(18, weight: 800),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EurosField(
            controller: _controller,
            error: _error,
            autofocus: true,
            onSubmitted: _save,
          ),
          const SizedBox(height: 10),
          Text(
            ongoing
                ? 'Pour $label et les mois suivants. Les mois d’avant gardent '
                      'leur prix.'
                : 'Pour $label seulement.',
            style: nunito(13, weight: 600, color: Cozy.muted),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: Cozy.muted),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _save,
          style: FilledButton.styleFrom(
            backgroundColor: Cozy.sage,
            foregroundColor: Cozy.onSage,
          ),
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}
