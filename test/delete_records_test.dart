import 'package:drift/drift.dart';
import 'package:fit_book/database/database.dart';
import 'package:fit_book/diary/diary_state.dart';
import 'package:fit_book/main.dart';
import 'package:fit_book/settings/delete_records_button.dart';
import 'package:fit_book/settings/settings_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'mock_tests.dart';
import 'test_utils.dart';

Future<int> _foodId() =>
    db.foods.insertOne(FoodsCompanion.insert(name: 'Chicken'));

void main() async {
  final cases = <({
    String label,
    Future<void> Function() seed,
    TableInfo Function() table,
  })>[
    (
      label: 'Diary',
      seed: () async => db.diaries.insertOne(
            DiariesCompanion.insert(
              food: Value(await _foodId()),
              created: DateTime.now(),
              quantity: 1,
              unit: 'kg',
            ),
          ),
      table: () => db.diaries,
    ),
    (label: 'Food', seed: _foodId, table: () => db.foods),
    (
      label: 'Weight',
      seed: () => db.weights.insertOne(
            WeightsCompanion.insert(
              created: DateTime.now(),
              unit: 'kg',
              amount: 100,
            ),
          ),
      table: () => db.weights,
    ),
  ];

  for (final deleteCase in cases) {
    testWidgets('DeleteRecords ${deleteCase.label}',
        (WidgetTester tester) async {
      await mockTests();
      await deleteCase.seed();
      final settings = await (db.settings.select()).getSingle();
      final settingsState = SettingsState(settings);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (context) => settingsState),
            ChangeNotifierProvider(create: (context) => DiaryState()),
          ],
          child: localizedApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => DeleteRecordsButton(pageContext: context),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Delete records'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(deleteCase.label));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete records'), findsNothing);

      final remaining = await db.select(deleteCase.table()).get();
      expect(remaining.length, equals(0));

      await db.close();
    });
  }
}
