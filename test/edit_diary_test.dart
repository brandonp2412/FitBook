import 'package:drift/drift.dart' hide isNull;
import 'package:fit_book/database/database.dart';
import 'package:fit_book/diary/diary_state.dart';
import 'package:fit_book/diary/edit_diary_page.dart';
import 'package:fit_book/diary/repeat_entries.dart';
import 'package:fit_book/diary/repeat_entries_page.dart';
import 'package:fit_book/l10n/l10n.dart';
import 'package:fit_book/main.dart';
import 'package:fit_book/settings/settings_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'mock_tests.dart';
import 'test_utils.dart';

Widget _wrap(
  Widget child,
  SettingsState settingsState, {
  Locale locale = const Locale('en'),
}) =>
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => settingsState),
        ChangeNotifierProvider(create: (_) => DiaryState()),
      ],
      child: localizedApp(home: child, locale: locale),
    );

Finder _fieldStarting(String label) => find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText?.startsWith(label) == true,
    );

void main() async {
  testWidgets('Add food uses a text button and opens food creation',
      (tester) async {
    await mockTests();
    final settings = SettingsState(await db.settings.select().getSingle());
    await tester.pumpWidget(_wrap(const EditDiaryPage(), settings));
    await tester.pumpAndSettle();
    final button = find.widgetWithText(TextButton, 'Add food');
    expect(button, findsOneWidget);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Add food to diary'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await db.close();
  });

  for (final isMeal in [false, true]) {
    testWidgets(
        'Existing ${isMeal ? 'meal' : 'food'} image reserves space on first frame',
        (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await mockTests();
      await db.settings.update().write(
            const SettingsCompanion(showImages: Value(true)),
          );
      final settingsState =
          SettingsState(await db.settings.select().getSingle());
      const image = Value('/tmp/diary-preview-test.jpg');
      final foodId = isMeal
          ? null
          : await db.foods.insertOne(
              FoodsCompanion.insert(name: 'Image food', imageFile: image),
            );
      final mealId = isMeal
          ? await db.meals.insertOne(
              MealsCompanion.insert(
                name: 'Image meal',
                created: DateTime.now(),
                imageFile: image,
              ),
            )
          : null;
      final id = await db.diaries.insertOne(
        DiariesCompanion.insert(
          food: Value(foodId),
          meal: Value(mealId),
          created: DateTime.now(),
          quantity: 2,
          unit: 'serving',
        ),
      );

      final initial = await EditDiaryPage.loadEntry(id);
      await tester.pumpWidget(
        _wrap(EditDiaryPage(id: id, initialEntry: initial), settingsState),
      );
      final name = find.byKey(const Key('name_field'));
      final initialRect = tester.getRect(name);
      expect(initialRect.top, greaterThan(250));
      expect(find.text(isMeal ? 'Image meal' : 'Image food'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(tester.getRect(name), initialRect);
      await db.close();
    });
  }

  testWidgets('EditDiary centers image action buttons',
      (WidgetTester tester) async {
    await mockTests();
    await db.settings.update().write(
          const SettingsCompanion(showImages: Value(true)),
        );
    final settingsState = SettingsState(await db.settings.select().getSingle());

    await tester.pumpWidget(_wrap(const EditDiaryPage(), settingsState));
    await tester.pumpAndSettle();

    final wrap = find.ancestor(
      of: find.text('Set image'),
      matching: find.byType(Wrap),
    );
    expect(wrap, findsOneWidget);
    expect(
      tester.getCenter(wrap).dx,
      closeTo(
        tester.view.physicalSize.width / tester.view.devicePixelRatio / 2,
        0.5,
      ),
    );

    await db.close();
  });

  testWidgets('EditDiary constrains images and pins save on desktop', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await mockTests();
    await db.settings.update().write(
          const SettingsCompanion(showImages: Value(true)),
        );
    final settingsState = SettingsState(await db.settings.select().getSingle());

    final mealId = await db.meals.insertOne(
      MealsCompanion.insert(
        name: 'Desktop meal',
        created: DateTime.now(),
        imageFile: const Value('/tmp/desktop-meal.jpg'),
      ),
    );
    final entryId = await db.diaries.insertOne(
      DiariesCompanion.insert(
        meal: Value(mealId),
        created: DateTime.now(),
        quantity: 1,
        unit: 'serving',
      ),
    );

    await tester.pumpWidget(_wrap(EditDiaryPage(id: entryId), settingsState));
    await tester.pumpAndSettle();

    final imageTarget = find
        .ancestor(
          of: find.byType(Image),
          matching: find.byType(InkWell),
        )
        .first;
    expect(tester.getSize(imageTarget).width, lessThanOrEqualTo(380));
    expect(find.widgetWithText(FilledButton, 'Save'), findsOneWidget);
    expect(find.widgetWithText(FloatingActionButton, 'Save'), findsNothing);

    await db.close();
  });

  testWidgets('EditDiary persists nutrient updates',
      (WidgetTester tester) async {
    await mockTests();
    final settings = await (db.settings.select()).getSingle();
    final settingsState = SettingsState(settings);

    final foodId = await db.foods.insertOne(
      FoodsCompanion.insert(
        name: 'Hamburger',
        calories: const Value(240),
        proteinG: const Value(20),
        carbohydrateG: const Value(3),
        fatG: const Value(4),
      ),
    );
    final entryId = await db.diaries.insertOne(
      DiariesCompanion.insert(
        food: Value(foodId),
        created: DateTime.now(),
        quantity: 1,
        unit: 'serving',
      ),
    );

    await tester.pumpWidget(
      _wrap(EditDiaryPage(id: entryId), settingsState),
    );
    await tester.pumpAndSettle();

    await tester.enterText(_fieldStarting('Calories'), '601');
    await tester.enterText(_fieldStarting('Protein'), '41');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();

    final savedFood = await (db.foods.select()
          ..where((food) => food.id.equals(foodId)))
        .getSingle();
    expect(savedFood.calories, 601);
    expect(savedFood.proteinG, 41);

    await db.close();
  });

  testWidgets('EditDiary formats and parses numbers with the selected locale',
      (WidgetTester tester) async {
    await mockTests();
    await db.settings.update().write(
          const SettingsCompanion(locale: Value('de')),
        );
    final settingsState = SettingsState(await db.settings.select().getSingle());
    final foodId = await db.foods.insertOne(
      FoodsCompanion.insert(
        name: 'Haferflocken',
        calories: const Value(240.5),
        proteinG: const Value(20.5),
      ),
    );
    final entryId = await db.diaries.insertOne(
      DiariesCompanion.insert(
        food: Value(foodId),
        created: DateTime.now(),
        quantity: 1.5,
        unit: 'serving',
      ),
    );
    final l10n = lookupAppLocalizations(const Locale('de'));

    await tester.pumpWidget(
      _wrap(
        EditDiaryPage(id: entryId),
        settingsState,
        locale: const Locale('de'),
      ),
    );
    await tester.pumpAndSettle();

    final quantityField = find.bySemanticsLabel(l10n.quantity);
    final caloriesField = _fieldStarting(l10n.calories);
    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: quantityField,
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text,
      '1,5',
    );
    expect(
      tester.widget<TextField>(caloriesField).controller?.text,
      '240,5',
    );

    await tester.enterText(quantityField, '2,5');
    await tester.enterText(caloriesField, '601,5');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(l10n.save));
    await tester.pumpAndSettle();

    final updatedEntry = await (db.diaries.select()
          ..where((entry) => entry.id.equals(entryId)))
        .getSingle();
    final updatedFood = await (db.foods.select()
          ..where((food) => food.id.equals(foodId)))
        .getSingle();
    expect(updatedEntry.quantity, 2.5);
    expect(updatedFood.calories, 601.5);

    await db.close();
  });

  testWidgets('EditDiary preserves OpenFoodFacts serving size on save',
      (WidgetTester tester) async {
    await mockTests();
    final settings = await (db.settings.select()).getSingle();
    final settingsState = SettingsState(settings);

    const initialServingSize = 250.0;
    const initialServingUnit = 'ml';
    final foodId = await db.foods.insertOne(
      FoodsCompanion.insert(
        name: 'Pure Premium Orange Juice Calcium And Vitamin D No Pulp',
        calories: const Value(110),
        servingSize: const Value(initialServingSize),
        servingUnit: const Value(initialServingUnit),
        proteinG: const Value(2),
        carbohydrateG: const Value(3),
        fatG: const Value(4),
      ),
    );
    final entryId = await db.diaries.insertOne(
      DiariesCompanion.insert(
        food: Value(foodId),
        created: DateTime.now(),
        quantity: 1,
        unit: 'serving',
      ),
    );

    await tester.pumpWidget(
      _wrap(EditDiaryPage(id: entryId), settingsState),
    );
    await tester.pumpAndSettle();

    const newQuantity = '3.5';
    await tester.enterText(find.bySemanticsLabel('Quantity'), newQuantity);
    await tester.enterText(
      _fieldStarting('Name'),
      'Pure Premium Orange Juice Calcium And Vitamin D No Pulp (Edited)',
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();

    final updatedEntry = await (db.diaries.select()
          ..where((entry) => entry.id.equals(entryId)))
        .getSingle();
    final savedFood = await (db.foods.select()
          ..where((food) => food.id.equals(updatedEntry.food!)))
        .getSingle();

    expect(savedFood.servingSize, initialServingSize);
    expect(savedFood.servingUnit, initialServingUnit);
    expect(updatedEntry.quantity, double.parse(newQuantity));

    await db.close();
  });

  testWidgets(
      'Selecting a meal in edit diary creates diary entry referencing that meal',
      (WidgetTester tester) async {
    await mockTests();
    final settings = await (db.settings.select()).getSingle();
    final settingsState = SettingsState(settings);

    final mealId = await db.meals.insertOne(
      MealsCompanion.insert(name: 'Chicken Bowl', created: DateTime.now()),
    );

    await tester.pumpWidget(_wrap(const EditDiaryPage(), settingsState));
    await tester.pumpAndSettle();

    await tester.enterText(_fieldStarting('Name'), 'Chicken');
    await tester.pumpAndSettle();
    await tester.tap(
      find
          .ancestor(
            of: find.text('Chicken Bowl'),
            matching: find.byType(ListTile),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();

    final entries = await db.diaries.select().get();
    expect(entries, hasLength(1));
    expect(entries.first.meal, mealId);
    expect(entries.first.food, isNull);

    await db.close();
  });

  testWidgets('Editing a meal diary entry persists the update to the database',
      (WidgetTester tester) async {
    await mockTests();
    final settings = await (db.settings.select()).getSingle();
    final settingsState = SettingsState(settings);

    final meal1Id = await db.meals.insertOne(
      MealsCompanion.insert(name: 'Breakfast Bowl', created: DateTime.now()),
    );
    final meal2Id = await db.meals.insertOne(
      MealsCompanion.insert(name: 'Lunch Wrap', created: DateTime.now()),
    );
    final entryId = await db.diaries.insertOne(
      DiariesCompanion.insert(
        meal: Value(meal1Id),
        created: DateTime.now(),
        quantity: 1,
        unit: 'serving',
      ),
    );

    await tester.pumpWidget(_wrap(EditDiaryPage(id: entryId), settingsState));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Clear selection'));
    await tester.pumpAndSettle();
    await tester.enterText(_fieldStarting('Name'), 'Lunch');
    await tester.pumpAndSettle();
    await tester.tap(
      find
          .ancestor(
            of: find.text('Lunch Wrap'),
            matching: find.byType(ListTile),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();

    final updated = await (db.diaries.select()
          ..where((entry) => entry.id.equals(entryId)))
        .getSingle();
    expect(updated.meal, meal2Id);
    expect(updated.food, isNull);

    await db.close();
  });

  testWidgets('Editing a meal diary entry persists its image change',
      (WidgetTester tester) async {
    await mockTests();
    await db.settings.update().write(
          const SettingsCompanion(showImages: Value(true)),
        );
    final settings = await db.settings.select().getSingle();
    final settingsState = SettingsState(settings);

    final mealId = await db.meals.insertOne(
      MealsCompanion.insert(
        name: 'Breakfast Bowl',
        created: DateTime.now(),
        imageFile: const Value('/tmp/breakfast.jpg'),
      ),
    );
    final entryId = await db.diaries.insertOne(
      DiariesCompanion.insert(
        meal: Value(mealId),
        created: DateTime.now(),
        quantity: 1,
        unit: 'serving',
      ),
    );

    await tester.pumpWidget(_wrap(EditDiaryPage(id: entryId), settingsState));
    await tester.pumpAndSettle();

    final imageTarget = find.ancestor(
      of: find.byType(Image),
      matching: find.byType(InkWell),
    );
    expect(imageTarget, findsOne);
    await tester.tap(imageTarget);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete image'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();

    final updatedMeal = await (db.meals.select()
          ..where((meal) => meal.id.equals(mealId)))
        .getSingle();
    expect(updatedMeal.imageFile, isNull);

    await db.close();
  });

  testWidgets(
      'Editing a food diary entry persists quantity change to the database',
      (WidgetTester tester) async {
    await mockTests();
    final settings = await (db.settings.select()).getSingle();
    final settingsState = SettingsState(settings);

    final foodId = await db.foods.insertOne(
      FoodsCompanion.insert(
        name: 'Oatmeal',
        calories: const Value(68),
        servingSize: const Value(100),
      ),
    );
    final entryId = await db.diaries.insertOne(
      DiariesCompanion.insert(
        food: Value(foodId),
        created: DateTime.now(),
        quantity: 100,
        unit: 'grams',
      ),
    );

    await tester.pumpWidget(_wrap(EditDiaryPage(id: entryId), settingsState));
    await tester.pumpAndSettle();

    await tester.enterText(find.bySemanticsLabel('Quantity'), '250');
    await tester.pump();
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();

    final updated = await (db.diaries.select()
          ..where((entry) => entry.id.equals(entryId)))
        .getSingle();
    expect(updated.quantity, 250.0);
    expect(updated.food, foodId);

    await db.close();
  });

  testWidgets('EditDiary defaults a serving quantity to one',
      (WidgetTester tester) async {
    await mockTests();
    await db.settings.update().write(
          const SettingsCompanion(entryUnit: Value('serving')),
        );
    final settingsState = SettingsState(await db.settings.select().getSingle());
    final foodId = await db.foods.insertOne(
      FoodsCompanion.insert(name: 'Soup', calories: const Value(120)),
    );
    final food = await (db.foods.select()..where((f) => f.id.equals(foodId)))
        .getSingle();

    await tester.pumpWidget(
      _wrap(EditDiaryPage(initialFood: food), settingsState),
    );
    await tester.pumpAndSettle();

    final quantity = tester.widget<EditableText>(
      find.descendant(
        of: find.bySemanticsLabel('Quantity'),
        matching: find.byType(EditableText),
      ),
    );
    expect(quantity.controller.text, '1');

    await db.close();
  });

  testWidgets('Repeat entry schedules the same meal again',
      (WidgetTester tester) async {
    await mockTests();
    final settingsState = SettingsState(await db.settings.select().getSingle());
    final mealId = await db.meals.insertOne(
      MealsCompanion.insert(name: 'Lunch', created: DateTime.now()),
    );
    final entryId = await db.diaries.insertOne(
      DiariesCompanion.insert(
        meal: Value(mealId),
        created: DateTime(2020),
        quantity: 2,
        unit: 'serving',
      ),
    );

    await tester.pumpWidget(_wrap(EditDiaryPage(id: entryId), settingsState));
    await tester.pumpAndSettle();
    final repeat = find.widgetWithText(TextButton, 'Repeat entry');
    expect(repeat, findsOneWidget);
    expect(
      find.descendant(of: find.byType(AppBar), matching: repeat),
      findsNothing,
    );
    expect(
      tester.getTopLeft(repeat).dy,
      greaterThan(tester.getBottomLeft(find.text('Fiber')).dy),
    );
    await tester.tap(find.text('Repeat entry'));
    await tester.pumpAndSettle();
    expect(find.text('Repeat entry'), findsOneWidget);
    await tester.tap(find.text('Schedule'));
    await tester.pumpAndSettle();

    expect(await db.diaries.select().get(), hasLength(1));
    final rule = await db.repeatEntries.select().getSingle();
    expect(rule.meal, mealId);
    expect(find.text('Repeating entry saved'), findsOneWidget);
    expect(find.text('Repeating entry · Every day'), findsOneWidget);
    await tester.tap(find.text('Repeating entry · Every day'));
    await tester.pumpAndSettle();
    expect(find.text('Edit repeating entry'), findsOneWidget);
    await tester.tap(find.widgetWithText(FloatingActionButton, 'Save'));
    await tester.pumpAndSettle();
    expect((await db.repeatEntries.select().getSingle()).id, rule.id);
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    await materializeRepeatEntries(db, now: tomorrow);
    await materializeRepeatEntries(db, now: tomorrow);
    final entries = await db.diaries.select().get();
    expect(entries, hasLength(2));
    final repeated = entries.firstWhere((entry) => entry.id != entryId);
    expect(repeatDayKey(repeated.created.toLocal()), repeatDayKey(tomorrow));
    expect(repeated.meal, mealId);
    expect(repeated.quantity, 2);
    expect(repeated.unit, 'serving');
    expect(repeated.repeatId, rule.id);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Repeating entry · Every day'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    for (final day in ['Tue', 'Thu', 'Fri', 'Sat', 'Sun']) {
      await tester.tap(find.widgetWithText(FilterChip, day));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.widgetWithText(FloatingActionButton, 'Save'));
    await tester.pumpAndSettle();
    expect((await db.repeatEntries.select().getSingle()).id, rule.id);
    expect(find.text('Repeating entry · Every Mon, Wed'), findsOneWidget);
    final manualId = await db.diaries.insertOne(
      DiariesCompanion.insert(
        meal: Value(mealId),
        created: DateTime(2020, 1, 2),
        quantity: 2,
        unit: 'serving',
      ),
    );
    await tester.pumpWidget(
      _wrap(
        EditDiaryPage(key: ValueKey(manualId), id: manualId),
        settingsState,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Repeat entry'), findsOneWidget);
    await tester.pumpWidget(_wrap(const RepeatEntriesPage(), settingsState));
    await tester.pumpAndSettle();
    expect(find.text('Repeating entries'), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);
    await tester.tap(find.text('Lunch'));
    await tester.pumpAndSettle();
    expect(find.text('Edit repeating entry'), findsOneWidget);
    await tester.tap(find.text('Stop repeating'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Stop repeating').last);
    await tester.pumpAndSettle();
    expect(await db.repeatEntries.select().get(), isEmpty);
    expect(await db.diaries.select().get(), hasLength(3));
    expect(find.text('No repeating entries'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await db.close();
  });
  test(
      'Food repeats catch up on selected weekdays without recreating deleted entries',
      () async {
    await mockTests();
    addTearDown(db.close);
    final foodId =
        await db.foods.insertOne(FoodsCompanion.insert(name: 'Repeat food'));
    final start = DateTime(2026, 11, 30); // Monday
    await db.repeatEntries.insertOne(
      RepeatEntriesCompanion.insert(
        food: Value(foodId),
        quantity: 100,
        unit: 'grams',
        weekdayMask: 1 | 4, // Monday and Wednesday
        hour: 8,
        minute: 30,
        nextDay: repeatDayKey(start),
        endDay: repeatDayKey(DateTime(2026, 12, 5)),
      ),
    );
    await materializeRepeatEntries(db, now: DateTime(2026, 11, 29));
    expect(await db.diaries.select().get(), isEmpty);
    await materializeRepeatEntries(db, now: DateTime(2026, 12, 2));
    final entries = await db.diaries.select().get();
    expect(
      entries.map((entry) => repeatDayKey(entry.created.toLocal())),
      unorderedEquals([20261130, 20261202]),
    );
    expect(
      entries.every(
        (entry) =>
            entry.food == foodId &&
            entry.quantity == 100 &&
            entry.unit == 'grams',
      ),
      isTrue,
    );
    await db.diaries.deleteWhere((row) => row.id.equals(entries.first.id));
    await materializeRepeatEntries(db, now: DateTime(2026, 12, 6));
    expect(await db.diaries.select().get(), hasLength(1));
    expect(await db.repeatEntries.select().get(), isEmpty);
  });
}
