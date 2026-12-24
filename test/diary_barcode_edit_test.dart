import 'package:drift/drift.dart' hide isNull;
import 'package:fit_book/bottom_nav.dart';
import 'package:fit_book/database/database.dart';
import 'package:fit_book/diary/diary_state.dart';
import 'package:fit_book/diary/edit_diary_page.dart';
import 'package:fit_book/main.dart';
import 'package:fit_book/scan_barcode.dart';
import 'package:fit_book/settings/settings_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'mock_tests.dart';
import 'test_utils.dart';

void main() {
  testWidgets('a scanned draft creates food only when the diary is saved',
      (tester) async {
    await mockTests();
    const barcode = '9423456789012';
    await db.barcodeCache.insertOne(
      BarcodeCacheCompanion.insert(
        barcode: barcode,
        productJson:
            '{"product_name":"Cached snack","nutriments":{"sodium_100g":0.2}}',
      ),
    );
    final settings = await db.settings.select().getSingle();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SettingsState(settings)),
          ChangeNotifierProvider(create: (_) => DiaryState()),
        ],
        child: localizedApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const EditDiaryPage(scannedBarcode: barcode),
                ),
              ),
              child: const Text('Open scan'),
            ),
          ),
        ),
      ),
    );

    Future<void> openScan() async {
      await tester.tap(find.text('Open scan'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'Cached snack'), findsOneWidget);
    }

    final foods = db.foods.select()
      ..where((food) => food.barcode.equals(barcode));
    await openScan();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(await foods.get(), isEmpty);
    expect(await db.diaries.select().get(), isEmpty);
    expect(await db.barcodeCache.select().get(), hasLength(1));

    await openScan();
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();

    final food = await foods.getSingle();
    expect(food.name, 'Cached snack');
    expect(food.sodiumMg, 0.2);
    expect((await db.diaries.select().getSingle()).food, food.id);
    await db.close();
  });

  testWidgets('scanned diary entry shows loading before filling in local food',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(600, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await mockTests();
    const barcode = '9412345678901';
    await db.foods.insertOne(
      FoodsCompanion.insert(
        name: 'Scanned snack',
        barcode: const Value(barcode),
        calories: const Value(180),
      ),
    );
    final settings = await db.settings.select().getSingle();
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => SettingsState(settings.copyWith(showImages: true)),
        child: localizedApp(home: const EditDiaryPage(scannedBarcode: barcode)),
      ),
    );

    expect(find.byType(EditDiaryPage), findsOneWidget);
    final bowl = find.byIcon(Icons.ramen_dining_rounded);
    expect(bowl, findsOneWidget);
    final photoArea = find.ancestor(of: bowl, matching: find.byType(ClipRRect));
    expect(tester.getSize(photoArea).height, 200);
    final nameField = find.byKey(const Key('name_field'));
    final loadingName = tester.widget<TextField>(nameField);
    expect(loadingName.decoration?.hintText, '…');
    expect(loadingName.enabled, isFalse);
    expect(find.widgetWithText(TextField, barcode), findsOneWidget);
    final loadingCalories = tester.widget<TextField>(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == 'Calories',
      ),
    );
    expect(loadingCalories.decoration?.hintText, '…');
    expect(loadingCalories.enabled, isFalse);

    await tester.pumpAndSettle();

    expect(bowl, findsNothing);
    expect(tester.widget<TextField>(nameField).enabled, isTrue);
    expect(
      tester
          .widget<TextField>(find.widgetWithText(TextField, '100'))
          .focusNode
          ?.hasFocus,
      isTrue,
    );
    expect(find.widgetWithText(TextField, 'Scanned snack'), findsOneWidget);
    expect(find.widgetWithText(TextField, '180'), findsOneWidget);
    expect(find.widgetWithText(TextField, barcode), findsOneWidget);

    final saveButton = find.byTooltip('Save');
    expect(tester.getBottomRight(saveButton).dy, closeTo(984, 1));
    tester.view.viewInsets = FakeViewPadding(
      bottom: 300 * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(tester.getBottomRight(saveButton).dy, closeTo(684, 1));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await db.close();
  });

  testWidgets('diary editor clears existing food barcode without duplication',
      (tester) async {
    await mockTests();
    await db.foods.deleteAll();
    final id = await db.foods.insertOne(
      FoodsCompanion.insert(
        name: 'Test snack',
        barcode: const Value('9412345678901'),
        calories: const Value(180),
        imageFile: const Value('snack-image.jpg'),
      ),
    );
    final food =
        await (db.foods.select()..where((f) => f.id.equals(id))).getSingle();
    final settings = await db.settings.select().getSingle();
    Widget editor(Food value) => MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => SettingsState(settings)),
            ChangeNotifierProvider(create: (_) => DiaryState()),
          ],
          child: localizedApp(
            home: Navigator(
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (_) => EditDiaryPage(initialFood: value),
              ),
            ),
          ),
        );
    await tester.pumpWidget(editor(food));
    await tester.pumpAndSettle();

    final saveButton = find.byTooltip('Save');
    final viewport = tester.getRect(find.byType(EditDiaryPage));
    expect(
      viewport.bottom - tester.getBottomRight(saveButton).dy,
      16 + BottomNav.totalOverlayHeight,
    );

    final barcodeField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.labelText == 'Barcode',
    );
    expect(
      tester.widget<TextField>(barcodeField).controller?.text,
      '9412345678901',
    );
    expect(
      tester.widget<ScanBarcode>(find.byType(ScanBarcode)).barcodeOnly,
      isTrue,
    );
    await tester.ensureVisible(barcodeField);
    await tester.enterText(barcodeField, '');
    await tester.pump();
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();

    final updated =
        await (db.foods.select()..where((f) => f.id.equals(id))).getSingle();
    expect(updated.barcode, isNull);
    expect(updated.name, food.name);
    expect(updated.calories, food.calories);
    expect(updated.imageFile, 'snack-image.jpg');
    expect((await db.foods.select().get()), hasLength(1));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(editor(updated));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(barcodeField).controller?.text, '');
    await db.close();
  });

  testWidgets('diary editor scanned barcode saves onto original food',
      (tester) async {
    await mockTests();
    await db.foods.deleteAll();
    final id = await db.foods.insertOne(
      FoodsCompanion.insert(
        name: 'Another test snack',
        calories: const Value(240),
      ),
    );
    final food =
        await (db.foods.select()..where((f) => f.id.equals(id))).getSingle();
    final settings = await db.settings.select().getSingle();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SettingsState(settings)),
          ChangeNotifierProvider(create: (_) => DiaryState()),
        ],
        child: localizedApp(home: EditDiaryPage(initialFood: food)),
      ),
    );
    await tester.pumpAndSettle();

    final scanner = tester.widget<ScanBarcode>(find.byType(ScanBarcode));
    expect(scanner.barcodeOnly, isTrue);
    final result = await resolveScannedBarcode(
      tester.element(find.byType(ScanBarcode)),
      '9423456789012',
      barcodeOnly: scanner.barcodeOnly,
    );
    expect(result.food, isNull);
    scanner.onBarcode(result.barcode!);
    await tester.pump();
    final barcodeField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.labelText == 'Barcode',
    );
    expect(
      tester.widget<TextField>(barcodeField).controller?.text,
      '9423456789012',
    );
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();

    final foods = await db.foods.select().get();
    expect(foods, hasLength(1));
    expect(foods.single.id, id);
    expect(foods.single.barcode, '9423456789012');
    expect(foods.single.calories, 240);
    await db.close();
  });
}
