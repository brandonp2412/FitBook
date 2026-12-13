import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:fit_book/database/database.dart';
import 'package:fit_book/settings/automatic_backup.dart';
import 'package:fit_book/settings/backup_archive.dart';
import 'package:fit_book/settings/backup_database.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

class _FakePathProvider extends PathProviderPlatform {
  _FakePathProvider(this.root);

  final Directory root;

  @override
  Future<String?> getApplicationDocumentsPath() async => root.path;

  @override
  Future<String?> getTemporaryPath() async {
    final temp = Directory(p.join(root.path, 'tmp'));
    await temp.create(recursive: true);
    return temp.path;
  }
}

List<String> _sideFiles(String path) => ['-journal', '-wal', '-shm']
    .where((suffix) => File('$path$suffix').existsSync())
    .toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory root;
  late String livePath;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('fitbook-safety-');
    livePath = p.join(root.path, backupDatabaseName);
    PathProviderPlatform.instance = _FakePathProvider(root);
  });

  tearDown(() async {
    await root.delete(recursive: true);
  });

  test('replacing the database updates connections that are already open',
      () async {
    sqlite3.open(livePath)
      ..execute('CREATE TABLE t(x); INSERT INTO t VALUES (1);')
      ..close();
    final other = sqlite3.open(livePath);
    final sourcePath = p.join(root.path, 'source.sqlite');
    sqlite3.open(sourcePath)
      ..execute('CREATE TABLE t(x); INSERT INTO t VALUES (1), (2), (3);')
      ..execute('PRAGMA user_version = 7')
      ..close();

    try {
      await replaceDatabase(sourcePath, livePath);

      expect(other.select('SELECT count(*) AS c FROM t').single['c'], 3);
      expect(other.select('PRAGMA user_version').single.values.single, 7);
      expect(_sideFiles(livePath), isEmpty);
    } finally {
      other.close();
    }
  });

  test('opening the app database waits for another writer', () async {
    final first = AppDatabase();
    await first.settings.select().getSingle();
    await first.close();

    final writer = sqlite3.open(livePath)..execute('BEGIN EXCLUSIVE');
    final database = AppDatabase();
    try {
      final opened = database.settings.select().getSingle();
      await Future<void>.delayed(const Duration(milliseconds: 500));
      writer.execute('COMMIT');
      await expectLater(opened, completes);
    } finally {
      writer.close();
      await database.close();
    }
  });

  test('clearing the database lets the app create a fresh one', () async {
    final database = AppDatabase();
    await database.settings.select().getSingle();
    await database.close();

    await clearDatabase(livePath);

    final check = sqlite3.open(livePath);
    try {
      expect(check.select('SELECT name FROM sqlite_master'), isEmpty);
      expect(check.select('PRAGMA user_version').single.values.single, 0);
    } finally {
      check.close();
    }
    expect(_sideFiles(livePath), isEmpty);

    final fresh = AppDatabase();
    try {
      expect(await fresh.settings.select().get(), hasLength(1));
    } finally {
      await fresh.close();
    }
  });

  group('automatic backup', () {
    const channel = MethodChannel('fitbook-test-backup');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    Future<void> setBackup({required bool enabled, String? path}) async {
      final database = AppDatabase();
      try {
        await database.settings.update().write(
              SettingsCompanion(
                automaticBackups: Value(enabled),
                backupPath: Value(path),
              ),
            );
      } finally {
        await database.close();
      }
    }

    Future<Setting> readSettings() async {
      final database = AppDatabase();
      try {
        return await database.settings.select().getSingle();
      } finally {
        await database.close();
      }
    }

    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test('reports a missing database without creating one', () async {
      expect(await runAutomaticBackup(channel: channel), 'database_missing');
      expect(File(livePath).existsSync(), isFalse);
    });

    test('skips when backups are off', () async {
      await setBackup(enabled: false, path: 'content://backups');
      var calls = 0;
      messenger.setMockMethodCallHandler(channel, (_) async {
        calls++;
        return 'done';
      });

      expect(await runAutomaticBackup(channel: channel), 'skipped');
      expect(calls, 0);
    });

    test('hands a valid archive to Android', () async {
      await setBackup(enabled: true, path: 'content://backups');
      String? uri;
      List<String>? entries;
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'save');
        final args = call.arguments as Map;
        uri = args['uri'] as String;
        final archive = ZipDecoder().decodeBytes(
          await File(args['path'] as String).readAsBytes(),
        );
        entries = archive.files.map((file) => file.name).toList();
        return 'done';
      });

      expect(await runAutomaticBackup(channel: channel), 'done');
      expect(uri, 'content://backups');
      expect(entries, contains(backupDatabaseName));
      expect(_sideFiles(livePath), isEmpty);
    });

    test('turns backups off when the folder is no longer reachable', () async {
      await setBackup(enabled: true, path: 'content://backups');
      messenger.setMockMethodCallHandler(channel, (_) async => 'no_access');

      expect(await runAutomaticBackup(channel: channel), 'no_access');
      expect((await readSettings()).automaticBackups, isFalse);
    });

    test('turns backups off when no folder was saved', () async {
      await setBackup(enabled: true);

      expect(await runAutomaticBackup(channel: channel), 'path_not_set');
      expect((await readSettings()).automaticBackups, isFalse);
    });
  });
}
