import 'package:depenses_cozy/features/subscriptions/subscription_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app_harness.dart';

void main() {
  setUpAll(setUpAppTests);

  testWidgets('abonnements : ajouter, cocher, changer le prix', (tester) async {
    final app = await AppHarness.start(tester);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    await tester.tap(find.text('Abonnements').last);
    await settle(tester);
    expect(find.textContaining('Aucun abonnement ce mois-ci'), findsOneWidget);

    await tester.tap(find.text('Ajouter un abonnement'));
    await settle(tester);
    final fields = find.descendant(
      of: find.byType(SubscriptionEditor),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), 'Netflix');
    await tester.enterText(fields.at(1), '13,99');
    await settle(tester);
    // Catégorie : Loisirs.
    await tester.tap(find.text('Autre').last);
    await settle(tester);
    await tester.tap(find.text('Loisirs').last);
    await settle(tester);
    // Jour du prélèvement, sur la grille : le 1er, puis aujourd'hui.
    await tester.tap(find.bySemanticsLabel('Le 1'));
    await settle(tester);
    expect(find.text('Prélevé le 1 de chaque mois'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Le ${now.day}'));
    await settle(tester);
    await app.screenshot('abonnement_nouveau');
    await tester.tap(find.text('Ajouter'));
    await settle(tester);

    expect(find.text('Netflix'), findsOneWidget);
    expect(find.text('13,99 €'), findsWidgets);

    // Cocher : la dépense arrive dans le calendrier, au jour du prélèvement
    // (par défaut, le jour de l'ajout).
    await tester.tap(find.bySemanticsLabel('Prélevé : Netflix'));
    await settle(tester);
    var day = await app.run(() => app.repo.watchDay(today).first);
    expect(day.single.expense.reason, 'Netflix');
    expect(day.single.expense.amountCents, 1399);
    expect(day.single.category.name, 'Loisirs');
    expect(find.textContaining('1 sur 1 prélevé'), findsOneWidget);
    await app.screenshot('abonnements');

    // Le prix augmente le mois prochain.
    await tester.tap(find.byTooltip('Mois suivant'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^Prix de Netflix')));
    await settle(tester);
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      '15,99',
    );
    await tester.tap(find.text('Enregistrer'));
    await settle(tester);
    expect(find.text('15,99 €'), findsWidgets);
    // L'ancien prix, barré, en dessous.
    final old = tester.widget<Text>(find.text('13,99 €').last);
    expect(old.style?.decoration, TextDecoration.lineThrough);
    await app.screenshot('abonnements_prix');

    // Le mois d'avant garde son prix, et sa dépense aussi.
    day = await app.run(() => app.repo.watchDay(today).first);
    expect(day.single.expense.amountCents, 1399);

    // Décocher le mois en cours retire la dépense.
    await tester.tap(find.byTooltip('Mois précédent'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Prélevé : Netflix'));
    await settle(tester);
    day = await app.run(() => app.repo.watchDay(today).first);
    expect(day, isEmpty);

    // Archiver (fin d'abonnement) : ce mois-ci est le dernier.
    await tester.tap(find.text('Netflix'));
    await settle(tester);
    await tester.tap(find.text('Archiver'));
    await settle(tester);
    await tester.tap(find.text('Archiver').last);
    await settle(tester);
    expect(find.text('Netflix'), findsOneWidget);
    // Le mois prochain, il est dans « Terminés », replié.
    await tester.tap(find.byTooltip('Mois suivant'));
    await settle(tester);
    expect(find.text('Netflix'), findsNothing);
    await tester.tap(find.text('Terminés (1)'));
    await settle(tester);
    expect(find.text('Netflix'), findsOneWidget);
    await app.screenshot('abonnements_termines');

    // Supprimer pour de bon.
    await tester.tap(find.byTooltip('Supprimer Netflix'));
    await settle(tester);
    await tester.tap(find.text('Supprimer').last);
    await settle(tester);
    expect(find.textContaining('Terminés'), findsNothing);
    final left = await app.run(() => app.db.select(app.db.subscriptions).get());
    expect(left, isEmpty);

    await app.stop();
  });

  testWidgets('la roue ouvre les réglages depuis chaque page', (tester) async {
    final app = await AppHarness.start(tester);
    for (final tab in ['Jour', 'Calendrier', 'Abonnements', 'Répartition']) {
      await tester.tap(find.text(tab).last);
      await settle(tester);
      await openSettingsPage(tester);
      expect(find.text('Seuils des humeurs'), findsOneWidget);
      await closeSettingsPage(tester);
      expect(find.text('Seuils des humeurs'), findsNothing);
    }
    await app.stop();
  });
}
