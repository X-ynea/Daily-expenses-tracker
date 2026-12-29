import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import 'backup_files.dart';
import 'backup_service.dart';

/// Section « Sauvegarde » des réglages : copier toutes les données dans un
/// fichier, ou les remplacer par celles d'un fichier.
class BackupSection extends ConsumerStatefulWidget {
  const BackupSection({super.key});

  @override
  ConsumerState<BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends ConsumerState<BackupSection> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Sauvegarde', style: nunito(18, weight: 800)),
        const SizedBox(height: 8),
        Text(
          'Toutes tes dépenses, abonnements et réglages dans un fichier, à ranger où '
          'tu veux (Drive, mail…). Pratique pour changer de téléphone.',
          style: nunito(13, weight: 600, color: Cozy.muted),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _BackupButton(
                icon: Icons.save_alt_rounded,
                label: 'Sauvegarder',
                filled: true,
                onPressed: _busy ? null : _save,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _BackupButton(
                icon: Icons.settings_backup_restore_rounded,
                label: 'Restaurer',
                filled: false,
                onPressed: _busy ? null : _restore,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _save() async {
    await _run(() async {
      final bytes = await ref.read(backupServiceProvider).export();
      final day = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final saved = await ref
          .read(backupFilesProvider)
          .save('depenses-sauvegarde-$day.json', bytes);
      if (saved) _tell('Sauvegarde enregistrée.');
    }, failure: 'La sauvegarde n’a pas pu être enregistrée.');
  }

  Future<void> _restore() async {
    await _run(() async {
      final bytes = await ref.read(backupFilesProvider).pick();
      if (bytes == null || !mounted) return;
      final BackupInfo backup;
      try {
        backup = BackupService.parse(bytes);
      } on FormatException catch (e) {
        _tell(e.message);
        return;
      }
      final ok = await _confirm(backup);
      if (ok != true) return;
      await ref.read(backupServiceProvider).restore(backup);
      _tell('Sauvegarde restaurée.');
    }, failure: 'La restauration a échoué, rien n’a été changé.');
  }

  Future<void> _run(
    Future<void> Function() action, {
    required String failure,
  }) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (_) {
      _tell(failure);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool?> _confirm(BackupInfo backup) {
    final date = DateFormat(
      "d MMMM yyyy 'à' HH:mm",
      'fr_FR',
    ).format(backup.createdAt.toLocal());
    final count = backup.expenseCount;
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Cozy.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Cozy.radiusItem),
        ),
        title: Text(
          'Restaurer cette sauvegarde ?',
          style: nunito(18, weight: 800),
        ),
        content: Text(
          'Sauvegarde du $date, avec $count '
          '${count > 1 ? 'dépenses' : 'dépense'}.\n\n'
          'Elle remplacera toutes les données actuelles de l’app.',
          style: nunito(14, weight: 600, color: Cozy.ink),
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
            child: const Text('Remplacer'),
          ),
        ],
      ),
    );
  }

  void _tell(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
      );
  }
}

class _BackupButton extends StatelessWidget {
  const _BackupButton({
    required this.icon,
    required this.label,
    required this.filled,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool filled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    const padding = EdgeInsets.symmetric(vertical: 14);
    final text = nunito(15, weight: 800);
    return filled
        ? FilledButton.icon(
            onPressed: onPressed,
            icon: Icon(icon, size: 20),
            label: Text(label),
            style: FilledButton.styleFrom(
              backgroundColor: Cozy.caramel,
              foregroundColor: Cozy.surface,
              shape: shape,
              padding: padding,
              textStyle: text,
            ),
          )
        : OutlinedButton.icon(
            onPressed: onPressed,
            icon: Icon(icon, size: 20),
            label: Text(label),
            style: OutlinedButton.styleFrom(
              foregroundColor: Cozy.ink,
              side: const BorderSide(color: Cozy.caramel, width: 1.5),
              shape: shape,
              padding: padding,
              textStyle: text,
            ),
          );
  }
}
