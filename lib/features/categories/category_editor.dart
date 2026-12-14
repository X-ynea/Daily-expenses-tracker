import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/db/database.dart';
import 'category_repository.dart';

/// Ouvre le panneau pour créer une catégorie, ou modifier [editing].
/// Renvoie la catégorie créée (null si annulé, ou pour une modification).
Future<Category?> showCategoryEditor(
  BuildContext context, {
  Category? editing,
}) {
  return showModalBottomSheet<Category>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Cozy.inkDeep.withValues(alpha: 0.45),
    builder: (_) => CategoryEditor(editing: editing),
  );
}

class CategoryEditor extends ConsumerStatefulWidget {
  const CategoryEditor({super.key, this.editing});

  final Category? editing;

  @override
  ConsumerState<CategoryEditor> createState() => _CategoryEditorState();
}

class _CategoryEditorState extends ConsumerState<CategoryEditor> {
  late final _name = TextEditingController(text: widget.editing?.name ?? '');
  int? _color;
  String? _error;
  bool _busy = false;

  bool get _isNew => widget.editing == null;

  @override
  void initState() {
    super.initState();
    _color = widget.editing?.color;
    if (_color == null) {
      ref.read(categoryRepositoryProvider).freeColor().then((c) {
        if (mounted && _color == null) setState(() => _color = c);
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.editing;
    final palette = [
      ...categoryPalette,
      if (editing != null && !categoryPalette.contains(editing.color))
        editing.color,
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Material(
        color: Cozy.background,
        borderRadius: BorderRadius.circular(32),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isNew ? 'Nouvelle catégorie' : 'Modifier la catégorie',
                style: fraunces(22),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _name,
                autofocus: _isNew,
                maxLength: 30,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                style: nunito(16, weight: 700),
                decoration: InputDecoration(
                  hintText: 'Nom (ex. Animaux)',
                  hintStyle: nunito(16, weight: 600, color: Cozy.disabled),
                  counterText: '',
                  errorText: _error,
                  filled: true,
                  fillColor: Cozy.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Cozy.inputBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Cozy.inputBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Cozy.sage, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Couleur', style: nunito(14, weight: 800)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final c in palette)
                    _Swatch(
                      color: c,
                      selected: c == _color,
                      onTap: () => setState(() => _color = c),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  if (editing != null && !editing.isFallback)
                    TextButton.icon(
                      onPressed: _busy ? null : _delete,
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Supprimer'),
                      style: TextButton.styleFrom(
                        foregroundColor: Cozy.danger,
                        textStyle: nunito(15, weight: 800),
                      ),
                    ),
                  const Spacer(),
                  FilledButton(
                    onPressed: _busy || _color == null ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: Cozy.sage,
                      foregroundColor: Cozy.onSage,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      textStyle: nunito(15, weight: 800),
                    ),
                    child: Text(_isNew ? 'Ajouter' : 'Enregistrer'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    final color = _color;
    if (color == null || _busy) return;
    setState(() => _busy = true);
    final repo = ref.read(categoryRepositoryProvider);
    try {
      final editing = widget.editing;
      if (editing == null) {
        final created = await repo.add(_name.text, color);
        if (mounted) Navigator.of(context).pop(created);
      } else {
        await repo.update(editing.id, name: _name.text, color: color);
        if (mounted) Navigator.of(context).pop();
      }
    } on CategoryNameException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final editing = widget.editing!;
    final repo = ref.read(categoryRepositoryProvider);
    final count = await repo.expenseCount(editing.id);
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Cozy.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Cozy.radiusItem),
        ),
        title: Text(
          'Supprimer « ${editing.name} » ?',
          style: nunito(18, weight: 800),
        ),
        content: Text(
          count == 0
              ? 'Aucune dépense n’est rangée dans cette catégorie.'
              : '${count > 1 ? 'Ses $count dépenses passeront' : 'Sa dépense passera'} '
                    'dans « Autre ».',
          style: nunito(14, weight: 600),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: Cozy.muted),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Cozy.danger,
              foregroundColor: Cozy.surface,
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await repo.delete(editing.id);
    if (mounted) Navigator.of(context).pop();
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final int color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Couleur',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Color(color),
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? Cozy.ink : Colors.transparent,
              width: 2.5,
            ),
          ),
          child: selected
              ? const Icon(Icons.check_rounded, color: Cozy.surface, size: 22)
              : null,
        ),
      ),
    );
  }
}
