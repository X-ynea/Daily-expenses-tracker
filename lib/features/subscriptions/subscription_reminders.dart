import 'dart:async';
import 'dart:io';
import 'dart:ui' show Color;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../app/providers.dart';
import '../../core/money.dart';
import 'subscription_repository.dart';

/// L'heure du rappel, le lendemain du prélèvement.
const reminderHour = 10;

/// Quand rappeler un prélèvement prévu le [due] : le lendemain à 10 h.
DateTime reminderTime(DateTime due) =>
    DateTime(due.year, due.month, due.day + 1, reminderHour);

/// Le texte du rappel.
({String title, String body}) reminderText(String name, int amountCents) => (
  title: 'Abonnement $name',
  body:
      'Prélevé hier (${formatEuros(amountCents)}) ? Vérifie ton compte, '
      'puis coche-le dans l’app.',
);

/// Rappels d'abonnements : le lendemain de chaque prélèvement prévu, une
/// notification invite à vérifier son compte, tant que le mois n'est pas
/// coché. Tout est programmé sur le téléphone, sans internet.
class SubscriptionReminders {
  SubscriptionReminders(this._ref);

  final Ref _ref;
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _channel = AndroidNotificationDetails(
    'abonnements',
    'Rappels d’abonnements',
    channelDescription:
        'Le lendemain d’un prélèvement, pour vérifier qu’il a bien eu lieu.',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
    icon: 'ic_notification',
    color: Color(0xFF56633F),
  );

  bool get _supported => Platform.isAndroid;

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Europe/Paris'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
      onDidReceiveNotificationResponse: (response) => _open(response.payload),
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      _open(launch!.notificationResponse?.payload);
    }
    _ready = true;
  }

  /// Toucher un rappel ouvre les abonnements, au mois du prélèvement.
  void _open(String? payload) {
    final month = DateTime.tryParse(payload ?? '');
    if (month == null) return;
    _ref.read(subscriptionsMonthProvider.notifier).show(month);
    _ref.read(homeTabProvider.notifier).select(subscriptionsTab);
  }

  /// Demande l'autorisation d'afficher des notifications (Android 13+).
  Future<void> requestPermission() async {
    if (!_supported) return;
    await _init();
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  /// Reprogramme tous les rappels des deux prochains mois.
  Future<void> reschedule() async {
    if (!_supported) return;
    await _init();
    final now = DateTime.now();
    final repo = _ref.read(subscriptionRepositoryProvider);
    final dues = await repo.unpaidDueDates(
      DateTime(now.year, now.month, now.day - 1),
      DateTime(now.year, now.month + 2, now.day),
    );
    await _plugin.cancelAll();
    for (final (:subscription, :due, :amountCents) in dues) {
      final at = reminderTime(due);
      if (!at.isAfter(now)) continue;
      final text = reminderText(subscription.name, amountCents);
      await _plugin.zonedSchedule(
        // Un identifiant par abonnement et par mois.
        id: subscription.id * 10000 + due.year % 100 * 100 + due.month,
        title: text.title,
        body: text.body,
        scheduledDate: tz.TZDateTime(
          tz.local,
          at.year,
          at.month,
          at.day,
          at.hour,
        ),
        notificationDetails: const NotificationDetails(android: _channel),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: monthOf(due).toIso8601String(),
      );
    }
  }
}

final subscriptionRemindersProvider = Provider<SubscriptionReminders>(
  SubscriptionReminders.new,
);

/// À surveiller depuis la racine de l'app : reprogramme les rappels au
/// démarrage et à chaque changement (ajout, prix, case cochée…).
final subscriptionRemindersUpdaterProvider = Provider<void>((ref) {
  if (!Platform.isAndroid) return;
  final reminders = ref.watch(subscriptionRemindersProvider);
  Timer? pending;
  void schedule() {
    pending?.cancel();
    pending = Timer(const Duration(milliseconds: 600), () {
      unawaited(reminders.reschedule().catchError((_) {}));
    });
  }

  schedule();
  final sub = ref
      .watch(subscriptionRepositoryProvider)
      .watchChanges()
      .listen((_) => schedule());
  ref.onDispose(() {
    pending?.cancel();
    sub.cancel();
  });
});
