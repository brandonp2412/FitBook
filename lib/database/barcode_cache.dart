import 'package:drift/drift.dart';

class BarcodeCache extends Table {
  TextColumn get barcode => text()();
  TextColumn get productJson => text()();

  @override
  Set<Column> get primaryKey => {barcode};
}
