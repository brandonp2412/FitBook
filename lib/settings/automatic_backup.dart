import 'dart:io';

import 'package:drift/drift.dart';
import 'package:fit_book/database/database.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'backup_archive.dart';

const automaticBackupChannel = MethodChannel('com.presley.fit_book/backup');

Future<void> automaticBackupEntryPoint() async {
  WidgetsFlutterBinding.ensureInitialized();
  String result;
  try {
    result = await runAutomaticBackup();
  } catch (error, stack) {
    debugPrint('FitBookBackup: $error\n$stack');
    result = 'retry';
  }
  await automaticBackupChannel.invokeMethod('finish', result);
}

/// Returns `done`, `skipped`, `retry`, `path_not_set`, `no_access` or
/// `database_missing`.
Future<String> runAutomaticBackup({
  MethodChannel channel = automaticBackupChannel,
}) async {
  final documents = await getApplicationDocumentsDirectory();
  final databasePath = p.join(documents.path, backupDatabaseName);
  if (!await File(databasePath).exists()) return 'database_missing';

  final database = AppDatabase();
  try {
    final settings = await database.settings.select().getSingle();
    if (!settings.automaticBackups) return 'skipped';

    final backupPath = settings.backupPath;
    if (backupPath == null) {
      await _disable(database);
      return 'path_not_set';
    }

    final temp = await getTemporaryDirectory();
    final workingDirectory = await temp.createTemp('fitbook-auto-backup-');
    try {
      final archive = await createBackupArchive(
        databasePath: databasePath,
        workingDirectory: workingDirectory,
      );
      final saved = await channel.invokeMethod<String>('save', {
        'uri': backupPath,
        'path': archive.path,
      });
      if (saved == 'no_access') await _disable(database);
      return saved ?? 'retry';
    } finally {
      await workingDirectory.delete(recursive: true);
    }
  } finally {
    await database.close();
  }
}

Future<void> _disable(AppDatabase database) => database.settings
    .update()
    .write(const SettingsCompanion(automaticBackups: Value(false)));
