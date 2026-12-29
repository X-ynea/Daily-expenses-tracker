import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/money.dart';
import '../../core/smiley_scale.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/segmented_toggle.dart';
import '../../core/widgets/smiley.dart';
import '../backup/backup_section.dart';
import '../categories/categories_section.dart';

/// Réglages : style des smileys, seuils de chaque humeur (pour une
/// dépense, le total d'un jour et le total d'un mois), catégories et
/// sauvegarde.
/// Ouvre les réglages par-dessus la page en cours (roue en haut à droite).
Future<void> openSettings(BuildContext context) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => const Scaffold(body: SettingsScreen()),
  ),
);

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  ThresholdScale _scale = ThresholdScale.expense;

  static const _scaleHints = {
    ThresholdScale.expense: 'Le smiley de chaque dépense.',
    ThresholdScale.day: 'Le smiley du total d’une journée (jour, calendrier).',
    ThresholdScale.month: 'Le smiley du total d’un mois (vue année).',
  };

  @override
  Widget build(BuildContext context) {
    final style = ref.watch(smileyStyleProvider).value ?? SmileyStyle.ronds;
    final thresholds = currentThresholds(ref, _scale);
    final repo = ref.read(settingsRepositoryProvider);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
        children: [
          Row(
            children: [
              RoundIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Retour',
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(width: 14),
              Expanded(child: Text('Réglages', style: fraunces(32))),
            ],
          ),
          const SizedBox(height: 20),
          Text('Style des smileys', style: nunito(18, weight: 800)),
          const SizedBox(height: 10),
          for (final s in SmileyStyle.values) ...[
            _StyleCard(
              style: s,
              selected: s == style,
              onTap: () => repo.setStyle(s),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 18),
          Text('Seuils des humeurs', style: nunito(18, weight: 800)),
          const SizedBox(height: 10),
          SegmentedToggle(
            options: {for (final s in ThresholdScale.values) s: s.label},
            selected: _scale,
            onChanged: (s) => setState(() => _scale = s),
          ),
          const SizedBox(height: 8),
          Text(
            _scaleHints[_scale]!,
            style: nunito(13, weight: 600, color: Cozy.muted),
          ),
          const SizedBox(height: 12),
          for (final mood in Mood.values) ...[
            _LevelRow(
              // La clé recrée les champs quand on change d'échelle.
              key: ValueKey((_scale, mood)),
              mood: mood,
              style: style,
              thresholds: thresholds,
              onChanged: (cents) => _save(mood.index, cents, thresholds),
            ),
            const SizedBox(height: 8),
          ],
          Align(
            child: TextButton.icon(
              onPressed: thresholds.toString() == _scale.defaults.toString()
                  ? null
                  : () => ref
                        .read(settingsRepositoryProvider)
                        .setThresholds(_scale, _scale.defaults),
              icon: const Icon(Icons.restart_alt_rounded),
              label: const Text('Valeurs par défaut'),
              style: TextButton.styleFrom(
                foregroundColor: Cozy.ink,
                textStyle: nunito(14, weight: 700),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const CategoriesSection(),
          const SizedBox(height: 18),
          const BackupSection(),
        ],
      ),
    );
  }

  /// Enregistre un seuil s'il reste entre ses voisins ; sinon prévient.
  Future<bool> _save(int level, int cents, List<int> current) async {
    final next = [...current]..[level] = cents;
    final ok = await ref
        .read(settingsRepositoryProvider)
        .setThresholds(_scale, next);
    if (!ok && mounted) {
      final low = level == 0 ? 0 : current[level - 1];
      final high = level == current.length - 1 ? null : current[level + 1];
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            content: Text(
              high == null
                  ? 'Le seuil doit dépasser ${formatEuros(low)}.'
                  : 'Le seuil doit être entre ${formatEuros(low)} '
                        'et ${formatEuros(high)}.',
            ),
          ),
        );
    }
    return ok;
  }
}

class _StyleCard extends StatelessWidget {
  const _StyleCard({
    required this.style,
    required this.selected,
    required this.onTap,
  });

  final SmileyStyle style;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Style ${style.label}',
      excludeSemantics: true,
      child: Material(
        color: Cozy.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Cozy.radiusItem),
          side: BorderSide(
            color: selected ? Cozy.sage : Colors.transparent,
            width: 2,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(Cozy.radiusItem),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
            child: Row(
              children: [
                SizedBox(
                  width: 74,
                  child: Text(style.label, style: nunito(15, weight: 800)),
                ),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final mood in Mood.values)
                        Smiley(mood: mood, style: style, size: 36),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                  color: selected ? Cozy.sage : Cozy.disabled,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Une humeur : son smiley, son nom et la tranche de montants. Le haut de
/// la tranche se modifie (sauf pour « Paniqué », au-delà du dernier seuil).
class _LevelRow extends StatelessWidget {
  const _LevelRow({
    super.key,
    required this.mood,
    required this.style,
    required this.thresholds,
    required this.onChanged,
  });

  final Mood mood;
  final SmileyStyle style;
  final List<int> thresholds;
  final Future<bool> Function(int cents) onChanged;

  @override
  Widget build(BuildContext context) {
    final i = mood.index;
    final low = i == 0 ? 0 : thresholds[i - 1];
    final last = i == thresholds.length;
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Cozy.surface,
        borderRadius: BorderRadius.circular(Cozy.radiusItem),
        boxShadow: Cozy.softShadow(),
      ),
      child: Row(
        children: [
          Smiley(mood: mood, style: style, size: 38),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(mood.label, style: nunito(15, weight: 800)),
                Text(
                  last
                      ? 'à partir de ${_euros(low)}'
                      : i == 0
                      ? 'moins de'
                      : 'de ${_euros(low)} à moins de',
                  style: nunito(12, weight: 600, color: Cozy.muted),
                ),
              ],
            ),
          ),
          if (!last)
            _AmountField(
              key: ValueKey('seuil-${mood.name}'),
              cents: thresholds[i],
              label: 'Seuil ${mood.label}',
              onSubmitted: onChanged,
            ),
        ],
      ),
    );
  }
}

String _euros(int cents) =>
    cents % 100 == 0 ? formatEurosShort(cents) : formatEuros(cents);

/// Champ « 15 € » : valide à la sortie du champ ou avec Entrée ; une valeur
/// refusée revient à l'ancienne.
class _AmountField extends StatefulWidget {
  const _AmountField({
    super.key,
    required this.cents,
    required this.label,
    required this.onSubmitted,
  });

  final int cents;
  final String label;
  final Future<bool> Function(int cents) onSubmitted;

  @override
  State<_AmountField> createState() => _AmountFieldState();
}

class _AmountFieldState extends State<_AmountField> {
  late final _controller = TextEditingController(text: _text(widget.cents));
  final _focus = FocusNode();

  static String _text(int cents) =>
      cents % 100 == 0 ? '${cents ~/ 100}' : centsToInput(cents);

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _submit();
    });
  }

  @override
  void didUpdateWidget(_AmountField old) {
    super.didUpdateWidget(old);
    if (old.cents != widget.cents && !_focus.hasFocus) {
      _controller.text = _text(widget.cents);
    }
  }

  Future<void> _submit() async {
    final cents = parseAmountInput(_controller.text.replaceAll('.', ','));
    if (cents == widget.cents) {
      _controller.text = _text(cents);
      return;
    }
    final ok = await widget.onSubmitted(cents);
    if (!ok && mounted) _controller.text = _text(widget.cents);
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 104,
      child: Semantics(
        label: widget.label,
        textField: true,
        child: TextField(
          controller: _controller,
          focusNode: _focus,
          textAlign: TextAlign.right,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
          ],
          onSubmitted: (_) => _focus.unfocus(),
          style: nunito(16, weight: 800),
          decoration: InputDecoration(
            hintText: '0',
            suffixText: ' €',
            isDense: true,
            filled: true,
            fillColor: Cozy.background,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Cozy.sage, width: 2),
            ),
          ),
        ),
      ),
    );
  }
}
