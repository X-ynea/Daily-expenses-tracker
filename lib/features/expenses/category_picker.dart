import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/db/database.dart';
import '../categories/category_editor.dart';

/// Ouvre la liste des catégories ; renvoie celle choisie (ou null).
Future<Category?> showCategoryPicker(
  BuildContext context, {
  required int? currentId,
  String hint =
      'Ton choix sera retenu pour les prochaines dépenses avec la même raison.',
}) {
  return showModalBottomSheet<Category>(
    context: context,
    // Hauteur selon le contenu : toutes les catégories visibles d'un coup.
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: Cozy.inkDeep.withValues(alpha: 0.45),
    builder: (_) => _CategoryPicker(currentId: currentId, hint: hint),
  );
}

class _CategoryPicker extends ConsumerWidget {
  const _CategoryPicker({required this.currentId, required this.hint});

  final int? currentId;
  final String hint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider).value ?? const [];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      // Un Material (et non un simple fond coloré) pour que les lignes
      // puissent dessiner leur sélection et l'effet au toucher.
      child: Material(
        color: Cozy.background,
        borderRadius: BorderRadius.circular(32),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 20, 8, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('Catégorie', style: fraunces(22)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: Text(hint, style: nunito(13, color: Cozy.muted)),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final c in categories)
                      ListTile(
                        minTileHeight: 52,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        leading: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: Color(c.color),
                            shape: BoxShape.circle,
                          ),
                        ),
                        title: Text(c.name, style: nunito(16, weight: 700)),
                        trailing: c.id == currentId
                            ? const Icon(Icons.check_rounded, color: Cozy.sage)
                            : null,
                        selected: c.id == currentId,
                        selectedTileColor: Cozy.card,
                        onTap: () => Navigator.of(context).pop(c),
                      ),
                    ListTile(
                      minTileHeight: 52,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      leading: const Icon(Icons.add_rounded, color: Cozy.sage),
                      title: Text(
                        'Nouvelle catégorie',
                        style: nunito(16, weight: 800, color: Cozy.sage),
                      ),
                      onTap: () async {
                        final created = await showCategoryEditor(context);
                        if (created != null && context.mounted) {
                          Navigator.of(context).pop(created);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
