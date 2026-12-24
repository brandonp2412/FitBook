import 'package:drift/drift.dart' hide Column;
import 'package:fit_book/diary/repeat_entries.dart';
import 'package:fit_book/diary/repeat_entry_page.dart';
import 'package:fit_book/l10n/l10n.dart';
import 'package:fit_book/main.dart';
import 'package:fit_book/utils.dart';
import 'package:material_ui/material_ui.dart';

class RepeatEntriesPage extends StatefulWidget {
  const RepeatEntriesPage({super.key});

  @override
  State<RepeatEntriesPage> createState() => _RepeatEntriesPageState();
}

class _RepeatEntriesPageState extends State<RepeatEntriesPage> {
  late final _rules = (db.repeatEntries.select().join([
    leftOuterJoin(db.foods, db.repeatEntries.food.equalsExp(db.foods.id)),
    leftOuterJoin(db.meals, db.repeatEntries.meal.equalsExp(db.meals.id)),
  ])
        ..orderBy([OrderingTerm.asc(db.repeatEntries.nextDay)]))
      .watch();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.repeatingEntries)),
      body: StreamBuilder(
        stream: _rules,
        builder: (context, snapshot) {
          if (snapshot.hasError)
            return Center(child: Text(l10n.loadDataFailed));
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());
          final rows = snapshot.data!;
          if (rows.isEmpty) return Center(child: Text(l10n.noRepeatingEntries));
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            itemCount: rows.length,
            itemBuilder: (context, index) {
              final row = rows[index];
              final rule = row.readTable(db.repeatEntries);
              final name = row.readTableOrNull(db.foods)?.name ??
                  row.readTableOrNull(db.meals)?.name ??
                  '';
              final date = repeatDateFromKey(rule.nextDay);
              final time = TimeOfDay(hour: rule.hour, minute: rule.minute);
              final next = nextRepeatDate(rule);
              final details = [
                '${formatDisplayNumber(context, rule.quantity)} ${localizedUnit(l10n, rule.unit)} · ${repeatFrequency(l10n, rule.weekdayMask)}',
                if (next != null)
                  l10n.repeatNextDate(
                    '${MaterialLocalizations.of(context).formatMediumDate(next)} · ${time.format(context)}',
                  ),
              ];
              return ListTile(
                leading: const Icon(Icons.repeat),
                title: Text(name),
                subtitle: Text(details.join('\n')),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<bool>(
                    builder: (_) => RepeatEntryPage(
                      entryName: name,
                      foodId: rule.food,
                      mealId: rule.meal,
                      quantity: rule.quantity,
                      unit: rule.unit,
                      initialDate: date,
                      rule: rule,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
