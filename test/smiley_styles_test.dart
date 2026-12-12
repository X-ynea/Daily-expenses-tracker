import 'package:depenses_cozy/core/smiley_scale.dart';
import 'package:depenses_cozy/core/widgets/smiley.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app_harness.dart';

/// Planche des 4 styles × 5 humeurs, pour vérifier les dessins.
void main() {
  testWidgets('planche des styles de smileys', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: RepaintBoundary(
            child: ColoredBox(
              color: const Color(0xFFF7ECDC),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final style in SmileyStyle.values)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final mood in Mood.values)
                            Padding(
                              padding: const EdgeInsets.all(6),
                              child: Smiley(mood: mood, style: style, size: 96),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(Smiley), findsNWidgets(20));
    if (takeScreenshots) {
      await expectLater(
        find.byType(RepaintBoundary).first,
        matchesGoldenFile('screenshots/smileys.png'),
      );
    }
  });
}
