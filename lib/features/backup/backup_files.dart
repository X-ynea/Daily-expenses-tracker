import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Écrire et choisir un fichier de sauvegarde. Le système (Android) propose
/// où le ranger : Drive, Téléchargements… L'app n'a pas besoin d'internet.
abstract class BackupFiles {
  /// Enregistre le fichier ; `false` si l'utilisateur annule.
  Future<bool> save(String fileName, Uint8List bytes);

  /// Le contenu du fichier choisi, ou `null` si l'utilisateur annule.
  Future<Uint8List?> pick();
}

class PickerBackupFiles implements BackupFiles {
  const PickerBackupFiles();

  @override
  Future<bool> save(String fileName, Uint8List bytes) async {
    final uri = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: 'application/json',
      dialogTitle: 'Enregistrer la sauvegarde',
    );
    return uri != null;
  }

  @override
  Future<Uint8List?> pick() async {
    final file = await FilePicker.pickFile(
      dialogTitle: 'Choisir une sauvegarde',
    );
    return file?.xFile.readAsBytes();
  }
}

final backupFilesProvider = Provider<BackupFiles>(
  (ref) => const PickerBackupFiles(),
);
