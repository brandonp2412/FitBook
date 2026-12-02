import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:fit_book/database/database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('version 58 databases gain a barcode cache and retain saved foods',
      () async {
    final directory = Directory.systemTemp.createTempSync();
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/fitbook.sqlite');
    final original = AppDatabase(executor: NativeDatabase(file));
    final id = await original.foods.insertOne(
      FoodsCompanion.insert(name: 'Saved food'),
    );
    await original.customStatement('ALTER TABLE diaries DROP COLUMN repeat_id');
    await original.customStatement('DROP TABLE repeat_entries');
    await original.customStatement('DROP TABLE barcode_cache');
    await original.customStatement('PRAGMA user_version = 58');
    await original.close();

    final upgraded = AppDatabase(executor: NativeDatabase(file));
    addTearDown(upgraded.close);
    expect(await upgraded.barcodeCache.select().get(), isEmpty);
    final saved = await (upgraded.foods.select()
          ..where((food) => food.id.equals(id)))
        .getSingle();
    expect(saved.name, 'Saved food');
  });

  test('independent databases seed their own starter foods', () async {
    for (var attempt = 0; attempt < 2; attempt++) {
      final database = AppDatabase(executor: NativeDatabase.memory());
      try {
        final count = await database
            .customSelect('SELECT COUNT(*) AS total FROM foods')
            .getSingle();
        expect(count.read<int>('total'), 7083);
        expect((await database.settings.select().get()).length, 1);
      } finally {
        await database.close();
      }
    }
  });
}
