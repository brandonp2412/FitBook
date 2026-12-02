import 'package:drift/drift.dart';
import 'package:fit_book/database/foods.dart';
import 'package:fit_book/database/meals.dart';

class RepeatEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get food => integer()
      .nullable()
      .references(Foods, #id, onDelete: KeyAction.cascade)();
  IntColumn get meal => integer()
      .nullable()
      .references(Meals, #id, onDelete: KeyAction.cascade)();
  RealColumn get quantity => real()();
  TextColumn get unit => text()();
  IntColumn get weekdayMask => integer()();
  IntColumn get hour => integer()();
  IntColumn get minute => integer()();
  // Local calendar dates stored as YYYYMMDD, independent of time zone changes.
  IntColumn get nextDay => integer()();
  IntColumn get endDay => integer()();
}
