import 'dart:convert';
import 'dart:io';

import 'package:fit_book/settings/whats_new.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_utils.dart';

void main() {
  testWidgets('Whats New uses localized release-note assets', (tester) async {
    // Find the newest changelog with a Japanese translation, so new
    // untranslated releases don't push the checked entry off the page.
    final translations = (jsonDecode(
      File('assets/changelog_l10n/ja.json').readAsStringSync(),
    ) as Map<String, dynamic>)
        .cast<String, String>();
    final names = Directory('assets/changelogs')
        .listSync()
        .map((file) => file.uri.pathSegments.last)
        .where((name) => RegExp(r'^\d+\.txt$').hasMatch(name))
        .map((name) => name.replaceAll('.txt', ''))
        .toList()
      ..sort(
        (a, b) => changelogDateFromTimestamp(int.parse(b))
            .compareTo(changelogDateFromTimestamp(int.parse(a))),
      );
    final index = names.indexWhere(translations.containsKey);
    expect(index, isNonNegative);
    final translated = translations[names[index]]!.split('\n').first;

    await tester.pumpWidget(
      localizedApp(
        home: const WhatsNew(),
        locale: const Locale('ja'),
      ),
    );
    await tester.pumpAndSettle();

    const pageSize = 10;
    for (var page = 0; page < index ~/ pageSize; page++) {
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
    }

    await tester.scrollUntilVisible(
      find.textContaining(translated),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining(translated), findsOneWidget);
  });

  group('changelogTranslationAssetCandidates', () {
    test('prefers the full region tag before the language fallback', () {
      expect(
        changelogTranslationAssetCandidates(const Locale('pt', 'BR')),
        [
          'assets/changelog_l10n/pt-BR.json',
          'assets/changelog_l10n/pt.json',
        ],
      );
    });

    test('uses one asset for language-only locales', () {
      expect(
        changelogTranslationAssetCandidates(const Locale('de')),
        ['assets/changelog_l10n/de.json'],
      );
    });
  });

  group('changelogDateFromTimestamp', () {
    test('converts Unix seconds', () {
      expect(
        changelogDateFromTimestamp(1786954594).millisecondsSinceEpoch,
        1786954594000,
      );
    });

    test('converts historical Windows ticks', () {
      expect(
        changelogDateFromTimestamp(134188838719418420).millisecondsSinceEpoch,
        1774410271941,
      );
    });
  });
}
