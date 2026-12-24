import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:fit_book/constants.dart';
import 'package:fit_book/database/database.dart';
import 'package:fit_book/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> mockTests() async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  TestWidgetsFlutterBinding.ensureInitialized();
  db = AppDatabase(
    executor: NativeDatabase.memory(),
  );
  await (db.settings.insertOnConflictUpdate(
    SettingsCompanion.insert(
      id: const Value(1),
      longDateFormat: "dd/MM/yy",
      shortDateFormat: 'd/M/yy',
      entryUnit: 'grams',
      foodUnit: 'grams',
      themeMode: ThemeMode.system.toString(),
      diarySummary: DiarySummary.division.toString(),
      favoriteNew: false,
      positiveReinforcement: const Value(false),
      reminders: const Value(false),
      selectEntryOnSubmit: false,
      showOthers: false,
      systemColors: false,
      showImages: const Value(false),
    ),
  ));
}

TextField findTextWidget(FinderBase<Element> of) => find
    .ancestor(
      matching: find.byType(TextField),
      of: of,
    )
    .evaluate()
    .first
    .widget as TextField;
