import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:fit_book/database/database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

List<String> _schemaSql(int version) {
  final snapshot = jsonDecode(
    File('drift_schemas/db/drift_schema_v$version.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  return [
    for (final entity in snapshot['fixed_sql'] as List<dynamic>)
      for (final statement in entity['sql'] as List<dynamic>)
        if (statement['dialect'] == 'sqlite') statement['sql'] as String,
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final version in [59, 60]) {
    test('v$version migration preserves diary data and repeat rules', () async {
      final directory = Directory.systemTemp.createTempSync('fitbook-repeat-');
      addTearDown(() => directory.deleteSync(recursive: true));
      final file = File('${directory.path}/legacy.sqlite');
      final legacy = sqlite3.open(file.path);
      final created = DateTime(2026, 11, 30).millisecondsSinceEpoch ~/ 1000;
      try {
        for (final statement in _schemaSql(59)) {
          legacy.execute(statement);
        }
        legacy.execute("INSERT INTO foods (id, name) VALUES (1, 'Saved food')");
        legacy.execute(
          "INSERT INTO diaries (id, food, created, quantity, unit) "
          "VALUES (1, 1, ?, 42, 'grams')",
          [created],
        );
        if (version == 60) {
          final repeatTable = _schemaSql(61).singleWhere(
            (sql) =>
                sql.startsWith('CREATE TABLE IF NOT EXISTS "repeat_entries"'),
          );
          legacy.execute(repeatTable);
          legacy.execute(
            "INSERT INTO repeat_entries "
            "(id, food, quantity, unit, weekday_mask, hour, minute, next_day, end_day) "
            "VALUES (1, 1, 42, 'grams', 127, 9, 0, 20261201, 20271201)",
          );
        }
        legacy.execute('PRAGMA user_version = $version');
      } finally {
        legacy.close();
      }

      final db = AppDatabase(executor: NativeDatabase(file));
      addTearDown(db.close);
      final diary = await db.diaries.select().getSingle();
      expect(diary.food, 1);
      expect(diary.quantity, 42);
      expect(diary.repeatId, isNull);
      expect((await db.foods.select().getSingle()).name, 'Saved food');
      final rules = await db.repeatEntries.select().get();
      if (version == 60) {
        expect(rules.single.nextDay, 20261201);
      } else {
        expect(rules, isEmpty);
      }
      final repeatId = await db.repeatEntries.insertOne(
        RepeatEntriesCompanion.insert(
          food: const Value(1),
          quantity: 42,
          unit: 'grams',
          weekdayMask: 127,
          hour: 9,
          minute: 0,
          nextDay: 20261201,
          endDay: 20271201,
        ),
      );
      await (db.diaries.update()..where((row) => row.id.equals(1))).write(
        DiariesCompanion(repeatId: Value(repeatId)),
      );
      await (db.repeatEntries.delete()..where((row) => row.id.equals(repeatId)))
          .go();
      expect((await db.diaries.select().getSingle()).repeatId, isNull);
      expect(
        (await db.customSelect('PRAGMA user_version').getSingle())
            .read<int>('user_version'),
        61,
      );
      await db.validateDatabaseSchema();
    });
  }
}
