import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'app/home_shell.dart';
import 'app/theme.dart';
import 'features/home_widget/widget_sync.dart';
import 'features/quick_add/quick_add_app.dart';
import 'features/subscriptions/subscription_reminders.dart';

Future<void> _setUp() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'fr_FR';
  await initializeDateFormatting('fr_FR');
}

Future<void> main() async {
  await _setUp();
  runApp(const ProviderScope(child: CozyApp()));
}

/// Point d'entrée de la popup du widget (QuickAddActivity, côté Android).
@pragma('vm:entry-point')
Future<void> quickAddMain() async {
  await _setUp();
  runApp(const ProviderScope(child: QuickAddApp()));
}

class CozyApp extends ConsumerWidget {
  const CozyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Garde le widget d'écran d'accueil à jour tant que l'app est ouverte.
    ref.watch(homeWidgetUpdaterProvider);
    // Et les rappels d'abonnements programmés.
    ref.watch(subscriptionRemindersUpdaterProvider);
    return MaterialApp(
      title: 'Dépenses',
      debugShowCheckedModeBanner: false,
      theme: buildCozyTheme(),
      locale: const Locale('fr', 'FR'),
      supportedLocales: const [Locale('fr', 'FR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const HomeShell(),
    );
  }
}
