import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import 'category_editor.dart';

/// Section « Catégories » des réglages : la liste, et l'ajout.
class CategoriesSection extends ConsumerWidget {
  const CategoriesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider).value ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Catégories', style: nunito(18, weight: 800)),
        const SizedBox(height: 8),
        Text(
          'Toucher une catégorie pour la renommer, changer sa couleur ou la '
          'supprimer.',
          style: nunito(13, weight: 600, color: Cozy.muted),
        ),
        const SizedBox(height: 10),
        Material(
          color: Cozy.surface,
          borderRadius: BorderRadius.circular(Cozy.radiusItem),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final c in categories)
                ListTile(
                  minTileHeight: 50,
                  leading: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: Color(c.color),
                      shape: BoxShape.circle,
                    ),
                  ),
                  title: Text(c.name, style: nunito(15, weight: 700)),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: Cozy.disabled,
                  ),
                  onTap: () => showCategoryEditor(context, editing: c),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Align(
          child: TextButton.icon(
            onPressed: () => showCategoryEditor(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Ajouter une catégorie'),
            style: TextButton.styleFrom(
              foregroundColor: Cozy.sage,
              textStyle: nunito(15, weight: 800),
            ),
          ),
        ),
      ],
    );
  }
}
