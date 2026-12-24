import 'package:drift/drift.dart';
import 'package:fit_book/database/database.dart';
import 'package:fit_book/diary/repeat_entries.dart';
import 'package:fit_book/bottom_nav.dart';
import 'package:fit_book/l10n/l10n.dart';
import 'package:fit_book/main.dart';
import 'package:fit_book/logging.dart';
import 'package:fit_book/utils.dart';
import 'package:material_ui/material_ui.dart';

/// Configures future copies of a food or meal diary entry.
class RepeatEntryPage extends StatefulWidget {
  const RepeatEntryPage({
    super.key,
    required this.foodId,
    required this.mealId,
    required this.quantity,
    required this.unit,
    required this.initialDate,
    this.entryName,
    this.sourceDiaryId,
    this.rule,
  });

  final int? foodId;
  final int? mealId;
  final double quantity;
  final String unit;
  final DateTime initialDate;
  final String? entryName;
  final int? sourceDiaryId;
  final RepeatEntry? rule;

  @override
  State<RepeatEntryPage> createState() => _RepeatEntryPageState();
}

class _RepeatEntryPageState extends State<RepeatEntryPage> {
  late DateTime _startDate;
  late TimeOfDay _time;
  bool _everyDay = true;
  late Set<int> _weekdays;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _startDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
    _time = TimeOfDay.fromDateTime(widget.initialDate);
    _weekdays = {widget.initialDate.weekday};
    final rule = widget.rule;
    if (rule != null) {
      _startDate = repeatDateFromKey(rule.nextDay);
      if (_startDate.isBefore(tomorrow)) _startDate = tomorrow;
      _time = TimeOfDay(hour: rule.hour, minute: rule.minute);
      _everyDay = rule.weekdayMask == 127;
      _weekdays = {
        for (var day = 1; day <= 7; day++)
          if (rule.weekdayMask & (1 << (day - 1)) != 0) day,
      };
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final end =
        DateTime(_startDate.year, _startDate.month, _startDate.day + 365);
    final mask = _everyDay
        ? 127
        : _weekdays.fold<int>(0, (mask, day) => mask | (1 << (day - 1)));
    try {
      await db.transaction(() async {
        final rule = widget.rule;
        final int id;
        if (rule == null) {
          id = await db.repeatEntries.insertOne(
            RepeatEntriesCompanion.insert(
              food: Value(widget.foodId),
              meal: Value(widget.mealId),
              quantity: widget.quantity,
              unit: widget.unit,
              weekdayMask: mask,
              hour: _time.hour,
              minute: _time.minute,
              nextDay: repeatDayKey(_startDate),
              endDay: repeatDayKey(end),
            ),
          );
        } else {
          id = rule.id;
          await (db.repeatEntries.update()..where((row) => row.id.equals(id)))
              .write(
            RepeatEntriesCompanion(
              weekdayMask: Value(mask),
              hour: Value(_time.hour),
              minute: Value(_time.minute),
              nextDay: Value(repeatDayKey(_startDate)),
              endDay: Value(
                rule.endDay > repeatDayKey(_startDate)
                    ? rule.endDay
                    : repeatDayKey(end),
              ),
            ),
          );
        }
        if (widget.sourceDiaryId != null) {
          await (db.diaries.update()
                ..where((row) => row.id.equals(widget.sourceDiaryId!)))
              .write(DiariesCompanion(repeatId: Value(id)));
        }
        await materializeRepeatEntries(db);
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      toast(context, context.l10n.repeatSaved);
      Navigator.pop(context, true);
    } catch (error, stack) {
      talker.handle(error, stack, 'Unable to save repeating entry');
      if (!mounted) return;
      setState(() => _saving = false);
      toast(context, context.l10n.repeatSaveFailed);
    }
  }

  Future<void> _stop() async {
    if (_saving || widget.rule == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.stopRepeating),
        content: Text(context.l10n.stopRepeatingConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.stopRepeating),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await (db.repeatEntries.delete()
            ..where((row) => row.id.equals(widget.rule!.id)))
          .go();
      if (mounted) {
        toast(context, context.l10n.repeatStopped);
        Navigator.pop(context, false);
      }
    } catch (error, stack) {
      talker.handle(error, stack, 'Unable to stop repeating entry');
      if (mounted) {
        setState(() => _saving = false);
        toast(context, context.l10n.repeatSaveFailed);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(
            widget.rule == null
                ? context.l10n.repeatEntry
                : context.l10n.editRepeat,
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.entryName != null)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  widget.entryName!,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                subtitle: Text(
                  "${formatDisplayNumber(context, widget.quantity)} ${localizedUnit(context.l10n, widget.unit)}",
                ),
              ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.l10n.startDate),
              subtitle: Text(
                MaterialLocalizations.of(context).formatMediumDate(_startDate),
              ),
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _startDate,
                  firstDate: widget.rule == null
                      ? DateTime.now()
                      : DateTime.now().add(const Duration(days: 1)),
                  lastDate: DateTime(2100),
                );
                if (date != null) setState(() => _startDate = date);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.l10n.timeOfDay),
              subtitle: Text(_time.format(context)),
              onTap: () async {
                final time =
                    await showTimePicker(context: context, initialTime: _time);
                if (time != null) setState(() => _time = time);
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.l10n.everyDay),
              subtitle: widget.rule == null
                  ? Text(context.l10n.repeatEveryDayForYear)
                  : Text(
                      context.l10n.repeatEndDate(
                        MaterialLocalizations.of(context).formatFullDate(
                          repeatDateFromKey(widget.rule!.endDay)
                              .subtract(const Duration(days: 1)),
                        ),
                      ),
                    ),
              value: _everyDay,
              onChanged: (value) => setState(() => _everyDay = value),
            ),
            if (!_everyDay) ...[
              const SizedBox(height: 8),
              Text(context.l10n.repeatOn),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: List.generate(7, (index) {
                  final weekday = index + 1;
                  final labels = [
                    context.l10n.weekdayMon,
                    context.l10n.weekdayTue,
                    context.l10n.weekdayWed,
                    context.l10n.weekdayThu,
                    context.l10n.weekdayFri,
                    context.l10n.weekdaySat,
                    context.l10n.weekdaySun,
                  ];
                  return FilterChip(
                    label: Text(labels[index]),
                    selected: _weekdays.contains(weekday),
                    onSelected: (selected) => setState(() {
                      if (selected)
                        _weekdays.add(weekday);
                      else
                        _weekdays.remove(weekday);
                    }),
                  );
                }),
              ),
            ],
            if (widget.rule != null) ...[
              const SizedBox(height: 24),
              Center(
                child: TextButton.icon(
                  onPressed: _saving ? null : _stop,
                  icon: const Icon(Icons.cancel_outlined),
                  label: Text(context.l10n.stopRepeating),
                ),
              ),
            ],
            const SizedBox(height: 100),
          ],
        ),
        floatingActionButton: Padding(
          padding: EdgeInsets.only(
            bottom: usesSideNavigation(context)
                ? 0
                : navigationBottomClearance(context),
          ),
          child: FloatingActionButton.extended(
            onPressed:
                _saving || (!_everyDay && _weekdays.isEmpty) ? null : _save,
            icon: const Icon(Icons.repeat),
            label: Text(
              widget.rule == null ? context.l10n.schedule : context.l10n.save,
            ),
          ),
        ),
      );
}
