import 'package:drift/drift.dart';
import 'package:fit_book/constants.dart';
import 'package:fit_book/database/database.dart';
import 'package:fit_book/main.dart';
import 'package:fit_book/l10n/l10n.dart';
import 'package:fit_book/reminders.dart';
import 'package:fit_book/reminder_schedule.dart';
import 'package:fit_book/settings/settings_state.dart';
import 'package:fit_book/settings/settings_surface.dart';
import 'package:fit_book/utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Future<void> setReminders(bool value, AppLocalizations l10n) async {
  await db.settings.update().write(SettingsCompanion(reminders: Value(value)));
  if (value) {
    await setupReminders(requestPermission: false);
    await notifyRemindersEnabled(l10n);
  } else {
    await cancelReminders();
  }
}

/// Native clock picker; values are saved in SQLite for background work and backups.
Widget reminderTimeTile({
  required BuildContext context,
  required ReminderMeal meal,
  required String title,
  required int minutes,
}) {
  final current = TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  return ListTile(
    key: Key('${meal.name}ReminderTimeTile'),
    leading: const Icon(Icons.access_time_outlined),
    title: Text(title),
    trailing: Text(current.format(context)),
    onTap: () async {
      final selected = await showTimePicker(
        context: context,
        initialTime: current,
      );
      if (selected == null) return;
      final newMinutes = selected.hour * 60 + selected.minute;
      if (newMinutes == minutes) return;
      await db.settings.update().write(
            switch (meal) {
              ReminderMeal.breakfast => SettingsCompanion(
                  breakfastReminderMinutes: Value(newMinutes),
                ),
              ReminderMeal.lunch => SettingsCompanion(
                  lunchReminderMinutes: Value(newMinutes),
                ),
              ReminderMeal.dinner => SettingsCompanion(
                  dinnerReminderMinutes: Value(newMinutes),
                ),
            },
          );
    },
  );
}

List<Widget> getDiarySettings({
  required BuildContext context,
  required String term,
  required SettingsState settings,
  required TextEditingController calories,
  required TextEditingController protein,
  required TextEditingController fat,
  required TextEditingController carb,
  required TextEditingController fiber,
}) {
  final l10n = context.l10n;

  return [
    if (l10n.diaryUnit.toLowerCase().contains(term))
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8),
        child: DropdownButtonFormField<String>(
          initialValue: settings.value.entryUnit,
          decoration: InputDecoration(labelText: l10n.diaryUnit),
          items: unitOptions.map((String value) {
            return DropdownMenuItem<String>(
              value: value,
              child: Text(localizedUnit(l10n, value)),
            );
          }).toList(),
          onChanged: (value) => db.settings.update().write(
                SettingsCompanion(entryUnit: Value(value!)),
              ),
        ),
      ),
    if (l10n.diarySummary.toLowerCase().contains(term))
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8),
        child: DropdownButtonFormField(
          initialValue: settings.value.diarySummary,
          decoration: InputDecoration(
            labelStyle: const TextStyle(),
            labelText: l10n.diarySummary,
          ),
          items: [
            DropdownMenuItem(
              value: DiarySummary.division.toString(),
              child: Text(l10n.diarySummaryDivision),
            ),
            DropdownMenuItem(
              value: DiarySummary.remaining.toString(),
              child: Text(l10n.diarySummaryRemaining),
            ),
            DropdownMenuItem(
              value: DiarySummary.both.toString(),
              child: Text(l10n.diarySummaryBoth),
            ),
            DropdownMenuItem(
              value: DiarySummary.none.toString(),
              child: Text(l10n.diarySummaryNone),
            ),
          ],
          onChanged: (value) => db.settings.update().write(
                SettingsCompanion(diarySummary: Value(value.toString())),
              ),
        ),
      ),
    if (l10n.dailyCaloriesKcal.toLowerCase().contains(term))
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8),
        child: TextField(
          controller: calories,
          onChanged: (value) => db.settings.update().write(
                SettingsCompanion(
                  dailyCalories: Value(parseDisplayInt(context, value)),
                ),
              ),
          onTap: () => selectAll(calories),
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: l10n.dailyCaloriesKcal),
        ),
      ),
    if (l10n.dailyProteinG.toLowerCase().contains(term))
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8),
        child: TextField(
          controller: protein,
          onChanged: (value) => db.settings.update().write(
                SettingsCompanion(
                  dailyProtein: value.trim().isEmpty
                      ? const Value(null)
                      : Value(parseDisplayInt(context, value)),
                ),
              ),
          onTap: () => selectAll(protein),
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: l10n.dailyProteinG),
        ),
      ),
    if (l10n.dailyFatG.toLowerCase().contains(term))
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8),
        child: TextField(
          controller: fat,
          onChanged: (value) => db.settings.update().write(
                SettingsCompanion(
                  dailyFat: Value(parseDisplayInt(context, value)),
                ),
              ),
          onTap: () => selectAll(fat),
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: l10n.dailyFatG),
        ),
      ),
    if (l10n.dailyCarbsG.toLowerCase().contains(term))
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8),
        child: TextField(
          controller: carb,
          onChanged: (value) => db.settings.update().write(
                SettingsCompanion(
                  dailyCarb: Value(parseDisplayInt(context, value)),
                ),
              ),
          onTap: () => selectAll(carb),
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: l10n.dailyCarbsG),
        ),
      ),
    if (l10n.dailyFiberG.toLowerCase().contains(term))
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8),
        child: TextField(
          controller: fiber,
          onChanged: (value) => db.settings.update().write(
                SettingsCompanion(
                  dailyFiber: Value(parseDisplayInt(context, value)),
                ),
              ),
          onTap: () => selectAll(fiber),
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: l10n.dailyFiberG),
        ),
      ),
    if (l10n.automaticDailies.toLowerCase().contains(term))
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Tooltip(
          message: l10n.automaticDailiesTooltip,
          child: ListTile(
            leading: const Icon(Icons.auto_mode),
            title: Text(l10n.automaticDailies),
            onTap: () async {
              final value = !settings.value.autoCalc;
              db.settings.update().write(
                    SettingsCompanion(autoCalc: Value(value)),
                  );

              if (!value) return;

              final bodyWeight = await (db.weights.select()
                    ..orderBy([
                      (u) => OrderingTerm(
                            expression: u.created,
                            mode: OrderingMode.desc,
                          ),
                    ])
                    ..limit(1))
                  .getSingle();

              if (!context.mounted) return;
              final macros = getMacros(bodyWeight.amount, bodyWeight.unit);
              calories.text = formatDisplayNumber(
                context,
                macros.calories,
                maximumFractionDigits: 0,
              );
              protein.text = formatDisplayNumber(
                context,
                macros.protein,
                maximumFractionDigits: 0,
              );
              fat.text = formatDisplayNumber(
                context,
                macros.fat,
                maximumFractionDigits: 0,
              );
              carb.text = formatDisplayNumber(
                context,
                macros.carb,
                maximumFractionDigits: 0,
              );
              db.settings.update().write(
                    SettingsCompanion(
                      dailyCalories: Value(macros.calories.toInt()),
                      dailyCarb: Value(macros.carb.toInt()),
                      dailyFat: Value(macros.fat.toInt()),
                      dailyProtein: Value(macros.protein.toInt()),
                    ),
                  );
            },
            trailing: Switch(
              value: settings.value.autoCalc,
              onChanged: (value) => db.settings.update().write(
                    SettingsCompanion(autoCalc: Value(value)),
                  ),
            ),
          ),
        ),
      ),
    if (l10n.selectNameOnSubmit.toLowerCase().contains(term))
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: ListTile(
          leading: const Icon(Icons.check),
          title: Text(l10n.selectNameOnSubmit),
          onTap: () => db.settings.update().write(
                SettingsCompanion(
                  selectEntryOnSubmit:
                      Value(!settings.value.selectEntryOnSubmit),
                ),
              ),
          trailing: Switch(
            value: settings.value.selectEntryOnSubmit,
            onChanged: (value) => db.settings.update().write(
                  SettingsCompanion(selectEntryOnSubmit: Value(value)),
                ),
          ),
        ),
      ),
    if (l10n.reminders.toLowerCase().contains(term))
      ListTile(
        key: const Key('remindersTile'),
        leading: const Icon(Icons.notifications),
        title: Text(l10n.reminders),
        onTap: () => setReminders(!settings.value.reminders, l10n),
        trailing: Switch(
          key: const Key('remindersSwitch'),
          value: settings.value.reminders,
          onChanged: (value) => setReminders(value, l10n),
        ),
      ),
    if (settings.value.reminders || term.isNotEmpty)
      for (final (meal, title, minutes) in [
        (
          ReminderMeal.breakfast,
          l10n.breakfastRemindersChannel,
          settings.value.breakfastReminderMinutes,
        ),
        (
          ReminderMeal.lunch,
          l10n.lunchRemindersChannel,
          settings.value.lunchReminderMinutes,
        ),
        (
          ReminderMeal.dinner,
          l10n.dinnerRemindersChannel,
          settings.value.dinnerReminderMinutes,
        ),
      ])
        if (term.isEmpty ||
            title.toLowerCase().contains(term) ||
            l10n.reminders.toLowerCase().contains(term))
          reminderTimeTile(
            context: context,
            meal: meal,
            title: title,
            minutes: minutes,
          ),
  ];
}

class DiarySettings extends StatefulWidget {
  final String initialTerm;

  const DiarySettings({super.key, this.initialTerm = ''});

  @override
  State<DiarySettings> createState() => _DiarySettingsState();
}

class _DiarySettingsState extends State<DiarySettings> {
  late final SettingsState settings;
  late final TextEditingController calories;
  late final TextEditingController protein;
  late final TextEditingController fat;
  late final TextEditingController carb;
  late final TextEditingController fiber;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    settings = context.read<SettingsState>();
    calories = TextEditingController(
      text: settings.value.dailyCalories == null
          ? ''
          : formatDisplayNumber(
              context,
              settings.value.dailyCalories!,
              maximumFractionDigits: 0,
            ),
    );
    protein = TextEditingController(
      text: settings.value.dailyProtein == null
          ? ''
          : formatDisplayNumber(
              context,
              settings.value.dailyProtein!,
              maximumFractionDigits: 0,
            ),
    );
    fat = TextEditingController(
      text: settings.value.dailyFat == null
          ? ''
          : formatDisplayNumber(
              context,
              settings.value.dailyFat!,
              maximumFractionDigits: 0,
            ),
    );
    carb = TextEditingController(
      text: settings.value.dailyCarb == null
          ? ''
          : formatDisplayNumber(
              context,
              settings.value.dailyCarb!,
              maximumFractionDigits: 0,
            ),
    );
    fiber = TextEditingController(
      text: settings.value.dailyFiber == null
          ? ''
          : formatDisplayNumber(
              context,
              settings.value.dailyFiber!,
              maximumFractionDigits: 0,
            ),
    );
  }

  @override
  void dispose() {
    calories.dispose();
    protein.dispose();
    fat.dispose();
    carb.dispose();
    fiber.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsState>();

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.diarySettings)),
      body: SettingsSurface(
        children: getDiarySettings(
          context: context,
          term: widget.initialTerm,
          calories: calories,
          protein: protein,
          settings: settings,
          fat: fat,
          carb: carb,
          fiber: fiber,
        ),
      ),
    );
  }
}
