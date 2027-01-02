import 'package:drafter/painting.dart';
import 'package:drift/drift.dart';
import 'package:fit_book/app_line.dart';
import 'package:fit_book/app_line_chart.dart';
import 'package:fit_book/constants.dart';
import 'package:fit_book/database/database.dart';
import 'package:fit_book/diary/diary_state.dart';
import 'package:fit_book/graph_page.dart';
import 'package:fit_book/main.dart';
import 'package:fit_book/settings/fields_picker.dart';
import 'package:fit_book/settings/settings_state.dart';
import 'package:line_chart/line_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'mock_tests.dart';
import 'test_utils.dart';

Future<void> _selectMetric(
  WidgetTester tester, {
  required String currentLabel,
  required String label,
  required String metric,
}) async {
  await tester.tap(find.text(currentLabel));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
  expect((await db.settings.select().getSingle()).lastGraph, metric);
}

void main() async {
  testWidgets('Graph page handles German at 200% text scale', (
    WidgetTester tester,
  ) async {
    await mockTests();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final settingsState = SettingsState(await db.settings.select().getSingle());
    await db.diaries.deleteAll();
    await db.weights.deleteAll();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (context) => settingsState),
          ChangeNotifierProvider(create: (context) => DiaryState()),
        ],
        child: localizedApp(
          home: const GraphPage(),
          locale: const Locale('de'),
          textScaler: const TextScaler.linear(2),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kalorien'), findsWidgets);
    expect(find.text('Noch keine Daten'), findsOneWidget);
    expect(tester.takeException(), equals(null));

    await db.close();
  });

  testWidgets('GraphPage diaries', (WidgetTester tester) async {
    await mockTests();
    final settings = await (db.settings.select()).getSingle();
    final settingsState = SettingsState(settings);

    await (db.diaries.insertAll([
      DiariesCompanion.insert(
        food: Value(
          await (db.foods.insertOne(
            FoodsCompanion.insert(
              name: 'Test 3',
              calories: const Value(1),
              servingWeight1G: const Value(1),
            ),
          )),
        ),
        created: DateTime.now(),
        quantity: 1,
        unit: 'serving',
      ),
      DiariesCompanion.insert(
        food: Value(
          await (db.foods.insertOne(
            FoodsCompanion.insert(
              name: 'Test 2',
              calories: const Value(1),
              servingWeight1G: const Value(1),
            ),
          )),
        ),
        created: DateTime.now().subtract(const Duration(days: 1)),
        quantity: 1,
        unit: 'serving',
      ),
      DiariesCompanion.insert(
        food: Value(
          await (db.foods.insertOne(
            FoodsCompanion.insert(
              name: 'Test 1',
              calories: const Value(1),
              servingWeight1G: const Value(1),
            ),
          )),
        ),
        created: DateTime.now().subtract(const Duration(days: 2)),
        quantity: 1,
        unit: 'serving',
      ),
    ]));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (context) => settingsState),
          ChangeNotifierProvider(create: (context) => DiaryState()),
        ],
        child: localizedApp(home: const GraphPage()),
      ),
    );
    await tester.pumpAndSettle();

    var currentLabel = 'Calories';
    for (final selection in [
      (label: 'Protein', metric: db.foods.proteinG.name),
      (label: 'Fat', metric: db.foods.fatG.name),
      (label: 'Carbs', metric: db.foods.carbohydrateG.name),
    ]) {
      await _selectMetric(
        tester,
        currentLabel: currentLabel,
        label: selection.label,
        metric: selection.metric,
      );
      currentLabel = selection.label;
      expect(find.text('No data yet'), findsNothing);
      expect(find.text('Value'), findsOne);
    }

    await db.close();
  });

  testWidgets('GraphPage includes meal diary entries in calorie graph', (
    WidgetTester tester,
  ) async {
    await mockTests();
    final settings = await (db.settings.select()).getSingle();
    final settingsState = SettingsState(settings);

    final foodId = await db.foods.insertOne(
      FoodsCompanion.insert(
        name: 'Rice',
        calories: const Value(130),
        servingSize: const Value(100),
        servingUnit: const Value('grams'),
      ),
    );
    final mealId = await db.meals.insertOne(
      MealsCompanion.insert(name: 'Rice Bowl', created: DateTime.now()),
    );
    await db.mealFoods.insertOne(
      MealFoodsCompanion.insert(
        meal: mealId,
        food: foodId,
        quantity: 1,
        unit: 'serving',
      ),
    );
    await db.diaries.insertOne(
      DiariesCompanion.insert(
        meal: Value(mealId),
        created: DateTime.now(),
        quantity: 1,
        unit: 'serving',
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (context) => settingsState),
          ChangeNotifierProvider(create: (context) => DiaryState()),
        ],
        child: localizedApp(home: const GraphPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No data yet'), findsNothing);

    await db.close();
  });

  testWidgets('GraphPage retains calories and body weight graphs', (
    WidgetTester tester,
  ) async {
    await mockTests();
    final settings = await (db.settings.select()).getSingle();
    final settingsState = SettingsState(settings);
    final now = DateTime.now();

    await db.weights.insertOne(
      WeightsCompanion.insert(created: now, unit: 'kg', amount: 75),
    );
    final foodId = await db.foods.insertOne(
      FoodsCompanion.insert(name: 'Test food', calories: const Value(500)),
    );
    await db.diaries.insertOne(
      DiariesCompanion.insert(
        food: Value(foodId),
        created: now,
        quantity: 1,
        unit: 'serving',
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (context) => settingsState),
          ChangeNotifierProvider(create: (context) => DiaryState()),
        ],
        child: localizedApp(home: const GraphPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Calories'));
    await tester.pump();
    expect(find.text('Calories & body weight'), findsNothing);
    expect(find.text('Body weight'), findsOne);

    await tester.tap(find.text('Body weight'));
    await tester.pumpAndSettle();
    expect(find.text('75.00 kg'), findsOne);
    expect((await db.settings.select().getSingle()).lastGraph, 'body-weight');

    await db.close();
  });

  testWidgets('GraphPage keeps graph controls within mobile margins', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await mockTests();
    final settings = await (db.settings.select()).getSingle();
    final settingsState = SettingsState(settings);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (context) => settingsState),
          ChangeNotifierProvider(create: (context) => DiaryState()),
        ],
        child: localizedApp(home: const GraphPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.getRect(find.text('Calories').first).left,
      greaterThanOrEqualTo(16),
    );
    final options = find.byKey(const Key('graph-options-button'));
    expect(find.widgetWithText(TextButton, 'Options'), findsOneWidget);
    expect(find.byTooltip('Options'), findsNothing);
    expect(tester.getRect(options).left, greaterThanOrEqualTo(16));
    expect(tester.getRect(options).right, lessThanOrEqualTo(374));
    expect(
      tester.getRect(options).top,
      greaterThan(tester.getRect(find.byType(AppLine)).bottom),
    );

    final fields = find.byKey(const Key('graph-fields-button'));
    expect(find.widgetWithText(TextButton, 'Fields'), findsOneWidget);
    expect(tester.getRect(fields).top, tester.getRect(options).top);
    expect(tester.getRect(fields).right, lessThanOrEqualTo(374));

    await tester.ensureVisible(options);
    await tester.tap(options);
    await tester.pumpAndSettle();
    expect(find.text('Data points'), findsOneWidget);
    expect(find.text('Customize fields'), findsNothing);
    await tester.tapAt(const Offset(195, 40));
    await tester.pumpAndSettle();

    await tester.ensureVisible(fields);
    await tester.tap(fields);
    await tester.pumpAndSettle();
    expect(find.byType(FieldsPicker), findsOneWidget);

    await db.close();
  });

  testWidgets('GraphPage limits desktop x-axis labels', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await mockTests();
    final settings = await (db.settings.select()).getSingle();
    final settingsState = SettingsState(settings);
    final foodId = await db.foods.insertOne(
      FoodsCompanion.insert(
        name: 'Desktop graph food',
        calories: const Value(100),
      ),
    );
    final now = DateTime.now();
    await db.diaries.insertAll(
      List.generate(
        20,
        (index) => DiariesCompanion.insert(
          food: Value(foodId),
          created: now.subtract(Duration(days: index * 7)),
          quantity: 1,
          unit: 'serving',
        ),
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (context) => settingsState),
          ChangeNotifierProvider(create: (context) => DiaryState()),
        ],
        child: localizedApp(home: const GraphPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('desktop-graph-controls')), findsOneWidget);
    expect(find.byKey(const Key('desktop-graph-chart')), findsOneWidget);
    expect(find.text('Start date'), findsOneWidget);
    expect(find.text('Stop date'), findsOneWidget);
    expect(find.text('Data points'), findsOneWidget);
    expect(find.text('Customize fields'), findsOneWidget);
    expect(find.byTooltip('Options'), findsNothing);
    expect(
      tester.getTopLeft(find.byKey(const Key('desktop-graph-controls'))).dy,
      lessThan(
        tester.getTopLeft(find.byKey(const Key('desktop-graph-chart'))).dy,
      ),
    );

    // The shared chart draws its x-axis labels onto the canvas, so verify
    // the same selection the renderer performs over FitBook's plot geometry.
    final dateFormat = DateFormat(settings.shortDateFormat);
    const labelCount = 20;
    final plotWidth = tester.getSize(find.byType(AppLineChart)).width - 48 - 8;
    final labels = [
      for (var index = 0; index < labelCount; index++)
        dateFormat.format(now.subtract(Duration(days: index * 7))),
    ];
    final centers = [
      for (var index = 0; index < labelCount; index++)
        plotWidth * index / (labelCount - 1),
    ];
    final widths = [
      for (final label in labels)
        measureChartText(label, fontSize: 12, weight: FontWeight.w600),
    ];
    final keep = capXAxisLabelIndices(
      selectXAxisLabelIndices(centers, widths, 12),
      8,
    );
    expect(keep.length, inInclusiveRange(2, 8));

    await db.close();
  });

  testWidgets('GraphPage defaults calories graph to weekly', (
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
        child: localizedApp(home: const GraphPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester
          .getSemantics(find.text('Week'))
          .flagsCollection
          .isSelected
          .toBoolOrNull(),
      isTrue,
    );

    await db.close();
  });
  testWidgets('Body weight graph uses desktop width for date ticks', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 650);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await mockTests();
    final settings = await db.settings.select().getSingle();
    final settingsState = SettingsState(settings);
    final now = DateTime.now();

    await db.weights.insertAll(
      List.generate(
        20,
        (index) => WeightsCompanion.insert(
          created: now.subtract(Duration(days: index * 7)),
          unit: 'kg',
          amount: 75 + index / 10,
        ),
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (context) => settingsState),
          ChangeNotifierProvider(create: (context) => DiaryState()),
        ],
        child: localizedApp(
          home: Scaffold(
            body: SizedBox(
              width: 1000,
              height: 650,
              child: AppLine(
                metric: 'body-weight',
                groupBy: Period.week,
                start: null,
                end: null,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppLineChart), findsOneWidget);
    expect(tester.takeException(), equals(null));

    // The shared chart draws its x-axis labels onto the canvas, so verify
    // the same selection the renderer performs over FitBook's plot geometry.
    final dateFormat = DateFormat(settings.shortDateFormat);
    const labelCount = 20;
    final plotWidth = tester.getSize(find.byType(AppLineChart)).width - 48 - 8;
    final labels = [
      for (var index = 0; index < labelCount; index++)
        dateFormat.format(now.subtract(Duration(days: index * 7))),
    ];
    final centers = [
      for (var index = 0; index < labelCount; index++)
        plotWidth * index / (labelCount - 1),
    ];
    final widths = [
      for (final label in labels)
        measureChartText(label, fontSize: 12, weight: FontWeight.w600),
    ];
    final keep = selectXAxisLabelIndices(centers, widths, 12);

    expect(keep.length, inInclusiveRange(7, 12));
    expect(keep.first, 0);
    expect(keep.last, labelCount - 1);

    final xs = [for (final index in keep) centers[index]];
    final gaps = [
      for (var i = 1; i < xs.length; i++) xs[i] - xs[i - 1],
    ];
    final smallestGap = gaps.reduce((a, b) => a < b ? a : b);
    final largestGap = gaps.reduce((a, b) => a > b ? a : b);
    expect(largestGap / smallestGap, lessThan(1.75));

    await db.close();
  });
}
