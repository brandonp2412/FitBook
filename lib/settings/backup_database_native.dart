import 'package:fit_book/database/database_connection_native.dart';
import 'package:sqlite3/sqlite3.dart';

abstract interface class BackupDatabase {
  void execute(String sql, [List<Object?> parameters = const []]);

  ResultSet select(String sql, [List<Object?> parameters = const []]);

  void close();
}

BackupDatabase openBackupDatabase(String path) =>
    _NativeBackupDatabase(sqlite3.open(path));

final class _NativeBackupDatabase implements BackupDatabase {
  _NativeBackupDatabase(this._database);

  final Database _database;

  @override
  void execute(String sql, [List<Object?> parameters = const []]) =>
      _database.execute(sql, parameters);

  @override
  ResultSet select(String sql, [List<Object?> parameters = const []]) =>
      _database.select(sql, parameters);

  @override
  void close() => _database.close();
}

void snapshotDatabase(String databasePath, String destinationPath) {
  final escapedPath = destinationPath.replaceAll("'", "''");
  final source = sqlite3.open(databasePath);
  try {
    configureConnection(source);
    source.execute("VACUUM INTO '$escapedPath'");
  } finally {
    source.close();
  }
}

Future<void> replaceDatabase(String sourcePath, String livePath) async {
  final source = sqlite3.open(sourcePath, mode: OpenMode.readOnly);
  try {
    await _copyDatabase(source, livePath);
  } finally {
    source.close();
  }
}

Future<void> clearDatabase(String livePath) async {
  final empty = sqlite3.openInMemory();
  try {
    await _copyDatabase(empty, livePath);
  } finally {
    empty.close();
  }
}

Future<void> _copyDatabase(Database source, String livePath) async {
  final live = sqlite3.open(livePath);
  try {
    configureConnection(live);
    await source.backup(live, nPage: -1).drain<void>();
  } finally {
    live.close();
  }
}
