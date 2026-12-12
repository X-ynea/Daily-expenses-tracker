import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../home_widget/widget_sync.dart';
import 'quick_add_panel.dart';

/// La popup ouverte par le widget d'écran d'accueil : juste le panneau
/// d'ajout, sur fond transparent, sans le reste de l'app.
class QuickAddApp extends StatelessWidget {
  const QuickAddApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ajout rapide',
      debugShowCheckedModeBanner: false,
      theme: buildCozyTheme().copyWith(
        scaffoldBackgroundColor: Colors.transparent,
      ),
      locale: const Locale('fr', 'FR'),
      supportedLocales: const [Locale('fr', 'FR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const QuickAddPopup(),
    );
  }
}

class QuickAddPopup extends ConsumerWidget {
  const QuickAddPopup({super.key});

  static void _close() => SystemNavigator.pop();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // Toucher à côté du panneau ferme la popup.
          Positioned.fill(
            child: GestureDetector(
              onTap: _close,
              child: ColoredBox(color: Cozy.inkDeep.withValues(alpha: 0.35)),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              top: false,
              child: QuickAddPanel(
                onClose: _close,
                onDone: () async {
                  await ref.read(homeWidgetSyncProvider).sync();
                  _close();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
