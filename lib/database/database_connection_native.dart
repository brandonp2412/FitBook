import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

QueryExecutor createNativeConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'fitbook.sqlite'));

    final cacheBase = (await getTemporaryDirectory()).path;
    sqlite3.tempDirectory = cacheBase;
    return NativeDatabase.createInBackground(
      file,
      logStatements: false,
      setup: configureConnection,
    );
  });
}

const busyTimeout = Duration(seconds: 5);
const _busyRetryDelay = Duration(milliseconds: 50);

void configureConnection(Database database) {
  database.busyHandler = _waitWhileBusy;
}

bool _waitWhileBusy(int attempts) {
  if (_busyRetryDelay * attempts >= busyTimeout) return false;
  sleep(_busyRetryDelay);
  return true;
}

QueryExecutor createWebConnection() {
  throw UnsupportedError('Web connection not supported on native platforms');
}
