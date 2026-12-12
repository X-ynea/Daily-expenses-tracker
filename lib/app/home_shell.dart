import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/breakdown/breakdown_screen.dart';
import '../features/calendar/calendar_screen.dart';
import '../features/quick_add/quick_add_panel.dart';
import '../features/today/today_screen.dart';
import 'providers.dart';
import 'theme.dart';

/// Écran principal : les onglets + la barre du bas avec le bouton +.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  /// (icône contour, icône pleine pour l'onglet actif, libellé)
  static const _tabs = [
    (Icons.emoji_emotions_outlined, Icons.emoji_emotions_rounded, 'Jour'),
    (Icons.calendar_month_outlined, Icons.calendar_month_rounded, 'Calendrier'),
    (Icons.pie_chart_outline_rounded, Icons.pie_chart_rounded, 'Répartition'),
    (Icons.settings_outlined, Icons.settings_rounded, 'Réglages'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(homeTabProvider);
    return Scaffold(
      body: IndexedStack(
        index: tab,
        children: const [
          TodayScreen(),
          CalendarScreen(),
          BreakdownScreen(),
          _ComingSoon('Les réglages des smileys arrivent à l\'étape 5.'),
        ],
      ),
      bottomNavigationBar: _BottomBar(
        current: tab,
        tabs: _tabs,
        onSelect: ref.read(homeTabProvider.notifier).select,
        onAdd: () => showQuickAdd(context),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.current,
    required this.tabs,
    required this.onSelect,
    required this.onAdd,
  });

  final int current;
  final List<(IconData, IconData, String)> tabs;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    Widget tab(int i) => Expanded(
      child: _TabButton(
        icon: tabs[i].$1,
        selectedIcon: tabs[i].$2,
        label: tabs[i].$3,
        selected: i == current,
        onTap: () => onSelect(i),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: Cozy.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Cozy.ink.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 84,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                tab(0),
                tab(1),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Tooltip(
                    message: 'Ajouter une dépense',
                    child: Material(
                      color: Cozy.sage,
                      shape: const CircleBorder(),
                      elevation: 3,
                      shadowColor: Cozy.sage.withValues(alpha: 0.5),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onAdd,
                        child: const SizedBox.square(
                          dimension: 56,
                          child: Icon(
                            Icons.add_rounded,
                            color: Cozy.onSage,
                            size: 30,
                            semanticLabel: 'Ajouter une dépense',
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                tab(2),
                tab(3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Onglet actif : icône pleine et texte en vert sauge ;
    // les autres : icône en contour, texte brun clair.
    final color = selected ? Cozy.sage : Cozy.muted;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? selectedIcon : icon, color: color, size: 26),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: nunito(11, weight: selected ? 800 : 700, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComingSoon extends StatelessWidget {
  const _ComingSoon(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: nunito(16, weight: 700, color: Cozy.muted),
        ),
      ),
    );
  }
}
