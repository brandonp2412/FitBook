import 'package:drift/drift.dart';
import 'package:fit_book/database/database.dart';
import 'package:fit_book/l10n/l10n.dart';

int repeatDayKey(DateTime date) =>
    date.year * 10000 + date.month * 100 + date.day;

DateTime repeatDateFromKey(int key) =>
    DateTime(key ~/ 10000, key ~/ 100 % 100, key % 100);

/// Materialize only elapsed calendar dates, atomically advancing each rule.
/// An edited or deleted generated entry is never recreated on the next check.
Future<void> materializeRepeatEntries(
  AppDatabase database, {
  DateTime? now,
}) async {
  final today = repeatDayKey((now ?? DateTime.now()).toLocal());
  await database.transaction(() async {
    final rules = await (database.repeatEntries.select()
          ..where((rule) => rule.nextDay.isSmallerOrEqualValue(today)))
        .get();
    for (final rule in rules) {
      var day = repeatDateFromKey(rule.nextDay);
      while (repeatDayKey(day) <= today && repeatDayKey(day) < rule.endDay) {
        if (rule.weekdayMask & (1 << (day.weekday - 1)) != 0) {
          final scheduled =
              DateTime(day.year, day.month, day.day, rule.hour, rule.minute);
          final existing = await (database.diaries.select()
                ..where(
                  (entry) => rule.food != null
                      ? entry.food.equals(rule.food!)
                      : entry.meal.equals(rule.meal!),
                )
                ..where((entry) => entry.created.equals(scheduled))
                ..limit(1))
              .getSingleOrNull();
          if (existing == null) {
            await database.diaries.insertOne(
              DiariesCompanion.insert(
                repeatId: Value(rule.id),
                food: Value(rule.food),
                meal: Value(rule.meal),
                quantity: rule.quantity,
                unit: rule.unit,
                created: scheduled,
              ),
            );
          }
        }
        day = DateTime(day.year, day.month, day.day + 1);
      }
      if (repeatDayKey(day) >= rule.endDay) {
        await (database.repeatEntries.delete()
              ..where((row) => row.id.equals(rule.id)))
            .go();
      } else {
        await (database.repeatEntries.update()
              ..where((row) => row.id.equals(rule.id)))
            .write(RepeatEntriesCompanion(nextDay: Value(repeatDayKey(day))));
      }
    }
  });
}

String repeatFrequency(AppLocalizations l10n, int mask) {
  if (mask == 127) return l10n.everyDay;
  final labels = [
    l10n.weekdayMon,
    l10n.weekdayTue,
    l10n.weekdayWed,
    l10n.weekdayThu,
    l10n.weekdayFri,
    l10n.weekdaySat,
    l10n.weekdaySun,
  ];
  return l10n.repeatOnDays(
    [
      for (var i = 0; i < 7; i++)
        if (mask & (1 << i) != 0) labels[i],
    ].join(', '),
  );
}

/// Resolve explicit associations first. For old v60 schedules without links,
/// recognize an unambiguous matching food/meal, quantity and unit.
Stream<RepeatEntry?> watchEntryRepeat(AppDatabase database, int diaryId) {
  final diaries = database.diaries;
  final rules = database.repeatEntries;
  final linked = database.alias(diaries, 'linked_diaries');
  final linkedEntries = database.selectOnly(linked)
    ..addColumns([linked.id])
    ..where(linked.repeatId.equalsExp(rules.id));
  final query = database.select(diaries).join([
    leftOuterJoin(
      rules,
      diaries.repeatId.equalsExp(rules.id) |
          (diaries.repeatId.isNull() &
              notExistsQuery(linkedEntries) &
              diaries.quantity.equalsExp(rules.quantity) &
              diaries.unit.equalsExp(rules.unit) &
              (diaries.food.equalsExp(rules.food) |
                  diaries.meal.equalsExp(rules.meal))),
    ),
  ])
    ..where(diaries.id.equals(diaryId));
  return query.watch().map((rows) {
    final matches = rows
        .map((row) => row.readTableOrNull(rules))
        .whereType<RepeatEntry>()
        .toList();
    return matches.length == 1 ? matches.single : null;
  });
}

DateTime? nextRepeatDate(RepeatEntry rule) {
  var day = repeatDateFromKey(rule.nextDay);
  while (repeatDayKey(day) < rule.endDay) {
    if (rule.weekdayMask & (1 << (day.weekday - 1)) != 0) return day;
    day = DateTime(day.year, day.month, day.day + 1);
  }
  return null;
}
