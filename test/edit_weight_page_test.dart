import 'package:drift/drift.dart';
import 'package:fit_book/animated_fab.dart';
import 'package:fit_book/database/database.dart';
import 'package:fit_book/diary/diary_state.dart';
import 'package:fit_book/main.dart';
import 'package:fit_book/settings/settings_state.dart';
import 'package:fit_book/weight/edit_weight_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'mock_tests.dart';
import 'test_utils.dart';

void main() async {
  testWidgets('EditWeightPage new', (WidgetTester tester) async {
    await mockTests();
    final settings = await (db.settings.select()).getSingle();
    final settingsState = SettingsState(settings);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (context) => settingsState),
          ChangeNotifierProvider(create: (context) => DiaryState()),
        ],
        child: localizedApp(
          home: EditWeightPage(
            weight: WeightsCompanion.insert(
              amount: 0,
              created: DateTime.now(),
              unit: 'kg',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Add weight'), findsOne);
    expect(find.text('Weight (kg)'), findsOne);

    await tester.enterText(find.bySemanticsLabel('Weight (kg)'), '100');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Add weight'), findsNothing);

    final weight = await (db.weights.select()).getSingle();
    expect(weight.amount, equals(100));

    await db.close();
  });

  testWidgets('EditWeightPage rejects invalid weight without closing', (
    WidgetTester tester,
  ) async {
    await mockTests();
    final settings = await (db.settings.select()).getSingle();
    final settingsState = SettingsState(settings);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (context) => settingsState),
          ChangeNotifierProvider(create: (context) => DiaryState()),
        ],
        child: localizedApp(
          home: EditWeightPage(
            weight: WeightsCompanion.insert(
              amount: 0,
              created: DateTime.now(),
              unit: 'kg',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.bySemanticsLabel('Weight (kg)'),
      'not-a-number',
    );
    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(find.text('Please enter a valid weight'), findsOne);
    expect(find.text('Add weight'), findsOne);
    expect(await db.weights.select().get(), isEmpty);

    await db.close();
  });

  testWidgets('EditWeightPage accepts locale decimal input', (
    WidgetTester tester,
  ) async {
    await mockTests();
    final settings = await (db.settings.select()).getSingle();
    final settingsState = SettingsState(settings);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (context) => settingsState),
          ChangeNotifierProvider(create: (context) => DiaryState()),
        ],
        child: localizedApp(
          locale: const Locale('es'),
          home: EditWeightPage(
            weight: WeightsCompanion.insert(
              amount: 0,
              created: DateTime.now(),
              unit: 'kg',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.bySemanticsLabel('Peso (kg)'), '72,5');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final weight = await (db.weights.select()).getSingle();
    expect(weight.amount, equals(72.5));

    await db.close();
  });

  testWidgets('EditWeightPage edit', (WidgetTester tester) async {
    await mockTests();
    final settings = await (db.settings.select()).getSingle();
    final settingsState = SettingsState(settings);
    var weight = WeightsCompanion.insert(
      created: DateTime.now(),
      unit: 'kg',
      amount: 100,
    );
    final id = await (db.weights.insertOne(weight));
    weight = weight.copyWith(id: Value(id));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (context) => settingsState),
          ChangeNotifierProvider(create: (context) => DiaryState()),
        ],
        child: localizedApp(
          home: EditWeightPage(
            weight: weight,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit weight'), findsOne);
    expect(find.text('Weight (kg)'), findsOne);
    expect(
      tester
          .widgetList<TextFormField>(find.byType(TextFormField))
          .any((field) => field.initialValue == '100.00 kg'),
      isTrue,
    );

    await tester.enterText(find.bySemanticsLabel('Weight (kg)'), '200');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Edit weight'), findsNothing);

    final editedWeight = await (db.weights.select()).getSingle();
    expect(editedWeight.amount, equals(200));

    await db.close();
  });
  testWidgets('EditWeightPage uses a two-column desktop form', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await mockTests();
    final settingsState = SettingsState(await db.settings.select().getSingle());

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (context) => settingsState),
          ChangeNotifierProvider(create: (context) => DiaryState()),
        ],
        child: localizedApp(
          home: EditWeightPage(
            weight: WeightsCompanion.insert(
              amount: 75,
              created: DateTime.now(),
              unit: 'kg',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AnimatedFab), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Save'), findsOneWidget);

    final weightField = find.bySemanticsLabel('Weight (kg)');
    final createdLabel = find.text('Created date');
    expect(
      tester.getRect(createdLabel).left,
      greaterThan(tester.getRect(weightField).right),
    );
    expect(tester.takeException(), equals(null));

    await db.close();
  });
}
