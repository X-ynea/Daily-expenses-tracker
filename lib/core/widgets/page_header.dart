import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../features/settings/settings_screen.dart';

/// Un bouton rond, fond carte : flèches, roue des réglages…
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon),
      style: IconButton.styleFrom(
        backgroundColor: Cozy.card,
        foregroundColor: Cozy.ink,
        disabledBackgroundColor: Cozy.card,
        disabledForegroundColor: Cozy.disabled,
        fixedSize: const Size(44, 44),
      ),
    );
  }
}

/// En-tête des pages : le titre à gauche, la roue des réglages à droite.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.onTitleTap});

  final String title;
  final VoidCallback? onTitleTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: onTitleTap,
            child: Text(
              title,
              style: fraunces(32),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        const SizedBox(width: 12),
        RoundIconButton(
          icon: Icons.settings_rounded,
          tooltip: 'Réglages',
          onPressed: () => openSettings(context),
        ),
      ],
    );
  }
}
