import 'dart:io';

import 'package:drift/native.dart';
import 'package:fit_book/database/database.dart';
import 'package:fit_book/database/failed_migrations_page.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Object> _openError(String path) async {
  final database = AppDatabase(
    executor: NativeDatabase.createInBackground(File(path)),
  );
  try {
    await database.customSelect('SELECT 1').get();
  } catch (error) {
    return error;
  } finally {
    await database.close();
  }
  fail('Opening $path should have failed');
}

void main() {
  testWidgets('offers only safe actions when the file cannot be opened',
      (tester) async {
    final error = await tester.runAsync(() async {
      final folder = await Directory.systemTemp.createTemp('fitbook-open-');
      try {
        return await _openError(folder.path);
      } finally {
        await folder.delete(recursive: true);
      }
    });
    var retries = 0;

    await tester.pumpWidget(
      FailedMigrationsPage(error: error!, onRetry: () async => retries++),
    );
    await tester.pump();

    expect(find.text("Can't open your database"), findsOneWidget);
    expect(find.text('Export data'), findsNothing);
    expect(find.text('Delete records'), findsNothing);
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(retries, 1);
  });

  testWidgets('keeps backup and delete for other database errors',
      (tester) async {
    await tester.pumpWidget(
      FailedMigrationsPage(
        error: StateError('broken migration'),
        onRetry: () async {},
      ),
    );
    await tester.pump();

    expect(find.text('Failed migrations'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Export data'), findsOneWidget);
    expect(find.text('Delete records'), findsOneWidget);
  });
}
