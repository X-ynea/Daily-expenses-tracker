import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/smiley_scale.dart';
import '../../core/widgets/smiley.dart';
import '../expenses/expense_repository.dart' show startOfDay;

/// Nom de la classe Kotlin du widget d'écran d'accueil.
const androidWidgetName = 'QuickAddWidgetProvider';

/// Le widget montre le smiley du total du jour. On lui donne deux images :
/// celle d'aujourd'hui, et celle d'une journée vide, qu'il affiche dès que la
/// date enregistrée n'est plus celle du jour (après minuit, sans ouvrir l'app).
const todayImageKey = 'smiley_today';
const emptyImageKey = 'smiley_empty';
const dateKey = 'smiley_date';

/// Dessine un smiley en PNG carré de [pixels] de côté.
Future<Uint8List> renderSmileyPng(
  Mood mood,
  SmileyStyle style, {
  int pixels = 192,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  SmileyPainter(mood, style).paint(canvas, Size.square(pixels.toDouble()));
  final image = await recorder.endRecording().toImage(pixels, pixels);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return bytes!.buffer.asUint8List();
}

/// Met le widget à jour : à lancer après chaque changement des dépenses du
/// jour, du style ou des seuils. Ne fait rien hors d'Android (tests).
class HomeWidgetSync {
  HomeWidgetSync(this._ref);

  final Ref _ref;
  String? _last;

  Future<void> sync() async {
    if (!Platform.isAndroid) return;
    final today = startOfDay(DateTime.now());
    final entries = await _ref
        .read(expenseRepositoryProvider)
        .watchDay(today)
        .first;
    final settings = _ref.read(settingsRepositoryProvider);
    final style = await settings.watchStyle().first;
    final thresholds = await settings.watchThresholds(ThresholdScale.day).first;
    final total = entries.fold<int>(0, (s, e) => s + e.expense.amountCents);
    final mood = moodFor(total, thresholds);
    final date = DateFormat('yyyy-MM-dd').format(today);

    final state = '$date/${mood.name}/${style.name}';
    if (state == _last) return;
    _last = state;

    await HomeWidget.saveFile(
      todayImageKey,
      await renderSmileyPng(mood, style),
      extension: 'png',
    );
    await HomeWidget.saveFile(
      emptyImageKey,
      await renderSmileyPng(moodFor(0, thresholds), style),
      extension: 'png',
    );
    await HomeWidget.saveWidgetData<String>(dateKey, date);
    await HomeWidget.updateWidget(androidName: androidWidgetName);
  }
}

final homeWidgetSyncProvider = Provider<HomeWidgetSync>(HomeWidgetSync.new);

/// À surveiller depuis la racine de l'app : relance la mise à jour du widget
/// quand les dépenses du jour, le style ou les seuils changent.
final homeWidgetUpdaterProvider = Provider<void>((ref) {
  final sync = ref.watch(homeWidgetSyncProvider);
  void run(_, _) => sync.sync();
  final today = startOfDay(DateTime.now());
  ref
    ..listen(dayEntriesProvider(today), run, fireImmediately: true)
    ..listen(smileyStyleProvider, run)
    ..listen(thresholdsProvider(ThresholdScale.day), run);
});
