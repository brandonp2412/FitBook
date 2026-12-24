import 'dart:convert';
import 'package:drift/drift.dart' hide isNull;
import 'package:fit_book/database/database.dart';
import 'package:fit_book/food/off_submission_page.dart';
import 'package:fit_book/l10n/l10n.dart';
import 'package:fit_book/main.dart';
import 'package:fit_book/settings/settings_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfoodfacts/openfoodfacts.dart';
import 'package:provider/provider.dart';
import 'mock_tests.dart';

void main() {
  // Valid single pixel PNG fixture, never sent to OFF.
  final png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jFZkAAAAASUVORK5CYII=',
  );
  final photo = Uri.dataFromBytes(png, mimeType: 'image/png').toString();
  test('OFF multipart image upload fields for all four categories', () async {
    OpenFoodAPIConfiguration.userAgent =
        UserAgent(name: 'FitBook', version: 'test');
    const user = User(userId: 'fixture', password: 'fixture-password');
    for (final field in [
      ImageField.FRONT,
      ImageField.NUTRITION,
      ImageField.INGREDIENTS,
      ImageField.PACKAGING,
    ]) {
      final request = await buildOffImageRequest(
        user,
        SendImage(
          barcode: '3017620422003',
          lang: OpenFoodFactsLanguage.ENGLISH,
          imageField: field,
          imageUri: offImageUri(photo),
        ),
      );
      expect(request.url.path, '/cgi/product_image_upload.pl');
      expect(request.url.scheme, 'https');
      expect(request.fields['user_id'], 'fixture');
      expect(request.fields['password'], 'fixture-password');
      expect(request.fields['code'], '3017620422003');
      expect(request.fields['imagefield'], '${field.offTag}_en');
      expect(request.files.single.field, 'imgupload_${field.offTag}_en');
      expect(request.files.single.filename, 'product.png');
      expect(request.files.single.contentType.toString(), 'image/png');
      expect(request.files.single.length, png.length);
      expect(await request.files.single.finalize().toBytes(), png);
    }
    expect(
      () => offImageExtension(Uint8List.fromList([0, 1, 2])),
      throwsFormatException,
    );
  });
  testWidgets('OFF reuses front photo and retries only failed images',
      (tester) async {
    await mockTests();
    await db.settings.update().write(
          const SettingsCompanion(
            offLogin: Value('test-user'),
            offPassword: Value('test-password'),
          ),
        );
    final state = SettingsState(await db.settings.select().getSingle());
    var writes = 0;
    final calls = <ImageField>[];
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => state,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: OffSubmissionPage(
            name: 'Example',
            barcode: '3017620422003',
            servingSize: 100,
            servingUnit: 'grams',
            nutrients: const {},
            frontImage: photo,
            photoPicker: (_) async => png,
            reader: (barcode) async => ProductResultV3()
              ..product = Product(barcode: barcode, nutrimentDataPer: '100g'),
            writer: (user, product) async {
              writes++;
              return Status(status: 1);
            },
            imageWriter: (user, image) async {
              expect(user.userId, 'test-user');
              expect(image.barcode, '3017620422003');
              expect(image.imageUri.data!.contentAsBytes(), png);
              calls.add(image.imageField);
              return Status(
                status: image.imageField == ImageField.NUTRITION &&
                        calls.where((f) => f == ImageField.NUTRITION).length ==
                            1
                    ? 0
                    : 1,
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final front = find.byKey(const ValueKey(ImageField.FRONT));
    expect(
      find.descendant(of: front, matching: find.byIcon(Icons.close)),
      findsOneWidget,
    );
    for (final field in [
      ImageField.NUTRITION,
      ImageField.INGREDIENTS,
      ImageField.PACKAGING,
    ]) {
      final row = find.byKey(ValueKey(field));
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: row,
          matching: find.byIcon(Icons.photo_library_outlined),
        ),
      );
      await tester.pumpAndSettle();
    }
    final review = find.byType(CheckboxListTile);
    await tester.ensureVisible(review);
    await tester.pumpAndSettle();
    await tester.tap(review);
    await tester.pumpAndSettle();
    final submit =
        find.widgetWithText(FilledButton, 'Submit to Open Food Facts');
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(writes, 1);
    expect(calls, [
      ImageField.FRONT,
      ImageField.NUTRITION,
      ImageField.INGREDIENTS,
      ImageField.PACKAGING,
    ]);
    expect(
      find.text('Product saved. Some photos failed to upload.'),
      findsOneWidget,
    );
    // Dismiss the message so it cannot intercept the retry button.
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    final retry = find.widgetWithText(FilledButton, 'Retry photos');
    await tester.ensureVisible(retry);
    await tester.pumpAndSettle();
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(writes, 1);
    expect(calls.last, ImageField.NUTRITION);
    expect(calls, hasLength(5));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await db.close();
  });

  test('Barcode validation and known mass or volume conversion', () {
    expect(validOffBarcode('3017620422003'), isTrue);
    expect(validOffBarcode('036000291452'), isTrue);
    expect(validOffBarcode('3017620422004'), isFalse);
    expect(validOffBarcode('00000000'), isFalse);
    expect(validOffBarcode('abc'), isFalse);
    expect(offNutritionFactor(25, 'grams'), 4);
    expect(offNutritionFactor(250, 'milliliters'), .4);
    expect(offNutritionFactor(1, 'serving'), isNull);
  });
  test('Product sends explicit basis and units, omits unknowns', () {
    final product = buildOffProduct(
      barcode: '3017620422003',
      name: 'Example',
      nutrients: {
        Nutrient.energyKCal: 100,
        Nutrient.sodium: .05,
        Nutrient.proteins: 0,
      },
    );
    final fields = product.toServerData();
    expect(fields['nutrition_data_per'], '100g');
    expect(fields['nutriment_sodium_unit'], 'g');
    expect(fields['nutriment_energy-kcal_unit'], 'kcal');
    expect(
      product.nutriments!.getValue(Nutrient.proteins, PerSize.oneHundredGrams),
      0,
    );
    expect(
      product.nutriments!.getValue(Nutrient.fat, PerSize.oneHundredGrams),
      isNull,
    );
    expect(
      buildOffProduct(
        barcode: '3017620422003',
        name: 'Example',
        nutrients: {},
      ).toServerData().containsKey('nutrition_data_per'),
      isFalse,
    );
  });
  for (final scenario in [
    'success',
    'rejected',
    'basis conflict',
    'logged out',
    'invalid barcode',
  ]) {
    testWidgets('OFF submission: $scenario', (tester) async {
      await mockTests();
      await db.settings.update().write(
            SettingsCompanion(
              offLogin: Value(scenario == 'logged out' ? null : 'test-user'),
              offPassword: const Value('test-password'),
            ),
          );
      final state = SettingsState(await db.settings.select().getSingle());
      Product? sent;
      User? account;
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => state,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: OffSubmissionPage(
              name: 'Example food',
              barcode:
                  scenario == 'invalid barcode' ? 'invalid' : '3017620422003',
              servingSize: 25,
              servingUnit: 'grams',
              nutrients: const {
                Nutrient.energyKCal: 50,
                Nutrient.proteins: 0,
                Nutrient.sodium: .05,
              },
              reader: (barcode) async => ProductResultV3()
                ..product = Product(
                  barcode: barcode,
                  nutrimentDataPer:
                      scenario == 'basis conflict' ? 'serving' : '100g',
                ),
              writer: (user, product) async {
                account = user;
                sent = product;
                return Status(status: scenario == 'rejected' ? 0 : 1);
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final review = find.byType(CheckboxListTile);
      await tester.ensureVisible(review);
      await tester.pumpAndSettle();
      await tester.tap(review);
      await tester.pumpAndSettle();
      final submit =
          find.widgetWithText(FilledButton, 'Submit to Open Food Facts');
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      if (scenario == 'logged out') {
        expect(tester.widget<FilledButton>(submit).onPressed, isNull);
      } else {
        await tester.tap(submit);
        await tester.pumpAndSettle();
      }
      if (scenario == 'success' || scenario == 'rejected') {
        expect(account!.userId, 'test-user');
        expect(account!.password, 'test-password');
        expect(
          sent!.nutriments!
              .getValue(Nutrient.energyKCal, PerSize.oneHundredGrams),
          200,
        );
        expect(
          sent!.nutriments!.getValue(Nutrient.sodium, PerSize.oneHundredGrams),
          .2,
        );
        expect(
          sent!.nutriments!
              .getValue(Nutrient.proteins, PerSize.oneHundredGrams),
          isNull,
        );
      } else {
        expect(sent, isNull);
      }
      if (scenario == 'rejected')
        expect(
          find.textContaining('did not confirm submission'),
          findsOneWidget,
        );
      if (scenario == 'basis conflict')
        expect(
          find.textContaining('different or unknown nutrition basis'),
          findsOneWidget,
        );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await db.close();
    });
  }
}
