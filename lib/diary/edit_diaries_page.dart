import 'package:drift/drift.dart';
import 'package:fit_book/animated_fab.dart';
import 'package:fit_book/bottom_nav.dart';
import 'package:fit_book/constants.dart';
import 'package:fit_book/l10n/l10n.dart';
import 'package:fit_book/main.dart';
import 'package:fit_book/settings/settings_state.dart';
import 'package:fit_book/utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../database/database.dart';

class EditDiariesPage extends StatefulWidget {
  final List<int> diaryIds;

  const EditDiariesPage({super.key, required this.diaryIds});

  @override
  State<EditDiariesPage> createState() => _EditDiariesPageState();
}

class _EditDiariesPageState extends State<EditDiariesPage> {
  final quantityController = TextEditingController();
  final caloriesController = TextEditingController();
  final kilojoulesController = TextEditingController();
  final proteinController = TextEditingController();
  final carbController = TextEditingController();
  final fatController = TextEditingController();
  final fiberController = TextEditingController();
  late var settings = context.read<SettingsState>().value;
  final scrollCtrl = ScrollController();

  bool newFood = false;

  TextEditingController? nameController;
  String? unit;
  DateTime? created;
  Food? selectedFood;
  String? oldNames;
  String? oldUnits;
  String? oldQuantities;
  String? oldCalories;
  String? oldKj;
  String? oldProtein;
  String? oldCarb;
  String? oldFat;
  String? oldFiber;
  @override
  void initState() {
    super.initState();

    (db.diaries.selectOnly()
          ..addColumns([
            db.diaries.id,
            db.diaries.quantity,
            db.diaries.unit,
            db.foods.name,
            db.foods.calories,
            db.foods.proteinG,
            db.foods.carbohydrateG,
            db.foods.fatG,
            db.foods.fiberG,
          ])
          ..where(db.diaries.id.isIn(widget.diaryIds))
          ..join([innerJoin(db.foods, db.diaries.food.equalsExp(db.foods.id))]))
        .get()
        .then((results) {
      setState(() {
        oldNames =
            results.map((result) => result.read(db.foods.name)).join(', ');
        oldUnits =
            results.map((result) => result.read(db.diaries.unit)).join(', ');
        oldQuantities = results
            .map(
              (result) => formatDisplayNumber(
                context,
                result.read(db.diaries.quantity) ?? 0,
              ),
            )
            .join(', ');
        oldCalories = results
            .map(
              (result) => formatDisplayNumber(
                context,
                result.read(db.foods.calories) ?? 0,
                minimumFractionDigits: 2,
                maximumFractionDigits: 2,
              ),
            )
            .join(', ');
        oldKj = results
            .map(
              (result) => formatDisplayNumber(
                context,
                (result.read(db.foods.calories) ?? 0) * 4.184,
                minimumFractionDigits: 2,
                maximumFractionDigits: 2,
              ),
            )
            .join(', ');
        oldProtein = results
            .map(
              (result) => formatDisplayNumber(
                context,
                result.read(db.foods.proteinG) ?? 0,
                minimumFractionDigits: 2,
                maximumFractionDigits: 2,
              ),
            )
            .join(', ');
        oldCarb = results
            .map(
              (result) => formatDisplayNumber(
                context,
                result.read(db.foods.carbohydrateG) ?? 0,
                minimumFractionDigits: 2,
                maximumFractionDigits: 2,
              ),
            )
            .join(', ');
        oldFat = results
            .map(
              (result) => formatDisplayNumber(
                context,
                result.read(db.foods.fatG) ?? 0,
                minimumFractionDigits: 2,
                maximumFractionDigits: 2,
              ),
            )
            .join(', ');
        oldFiber = results
            .map(
              (result) => formatDisplayNumber(
                context,
                result.read(db.foods.fiberG) ?? 0,
                minimumFractionDigits: 2,
                maximumFractionDigits: 2,
              ),
            )
            .join(', ');
      });
    });
  }

  Future<void> _save() async {
    final quantity = parseDisplayNumber(context, quantityController.text);
    final calories = parseDisplayNumber(context, caloriesController.text);
    final protein = parseDisplayNumber(context, proteinController.text);
    final carb = parseDisplayNumber(context, carbController.text);
    final fat = parseDisplayNumber(context, fatController.text);
    final fiber = parseDisplayNumber(context, fiberController.text);

    final oldEntries = await (db.diaries.select()
          ..where((u) => u.id.isIn(widget.diaryIds)))
        .get();
    final entriesById = {for (final e in oldEntries) e.id: e};

    for (final id in widget.diaryIds) {
      final oldEntry = entriesById[id]!;
      int foodId;
      if (newFood) {
        foodId = await (db.foods.insertOne(
          FoodsCompanion.insert(
            name: nameController!.text,
            calories: Value(calories),
            proteinG: Value(protein),
            carbohydrateG: Value(carb),
            fatG: Value(fat),
            fiberG: Value(fiber),
            favorite: Value(settings.favoriteNew),
          ),
        ));
      } else {
        foodId = selectedFood?.id ?? oldEntry.food ?? 0;
        await (db.foods.update()..where((u) => u.id.equals(foodId))).write(
          FoodsCompanion(
            calories: caloriesController.text.isNotEmpty
                ? Value(calories)
                : const Value.absent(),
            proteinG: proteinController.text.isNotEmpty
                ? Value(protein)
                : const Value.absent(),
            carbohydrateG: carbController.text.isNotEmpty
                ? Value(carb)
                : const Value.absent(),
            fatG: fatController.text.isNotEmpty
                ? Value(fat)
                : const Value.absent(),
            fiberG: fiberController.text.isNotEmpty
                ? Value(fiber)
                : const Value.absent(),
          ),
        );
      }
      final food = await (db.foods.select()..where((u) => u.id.equals(foodId)))
          .getSingle();
      final newEntry = DiariesCompanion(
        food: Value(food.id),
        quantity: Value(quantity ?? oldEntry.quantity),
        unit: Value(unit ?? oldEntry.unit),
      );
      await (db.diaries.update()..where((u) => u.id.equals(id))).write(
        newEntry.copyWith(
          created: created != null ? Value(created!) : const Value.absent(),
        ),
      );
    }

    if (mounted) Navigator.pop(context);
  }

  Future<void> pickDate() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: created,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (pickedDate != null) {
      pickTime(pickedDate);
    }
  }

  Future<void> pickTime(DateTime pickedDate) async {
    if (!settings.longDateFormat.contains('h:mm') &&
        !settings.longDateFormat.contains('H:mm'))
      return setState(() {
        created = pickedDate;
      });

    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(created ?? DateTime.now()),
    );

    if (pickedTime != null) {
      setState(() {
        created = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          pickedTime.hour,
          pickedTime.minute,
        );
      });
    }
  }

  Future<List<String>> _search(String term) async {
    return await (db.foods.selectOnly()
          ..where(db.foods.name.contains(term.toLowerCase()))
          ..limit(30)
          ..orderBy([
            OrderingTerm(
              expression: db.foods.favorite,
              mode: OrderingMode.desc,
            ),
          ])
          ..addColumns([db.foods.name, db.foods.favorite]))
        .get()
        .then(
          (results) =>
              results.map((result) => result.read(db.foods.name)!).toList(),
        );
  }

  @override
  Widget build(BuildContext context) {
    settings = context.watch<SettingsState>().value;
    final l10n = context.l10n;
    final desktop = usesSideNavigation(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.editEntries(widget.diaryIds.length)),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () async {
              await showDialog(
                context: context,
                builder: (BuildContext dialogContext) {
                  return AlertDialog(
                    title: Text(l10n.confirmDelete),
                    content: Text(
                      l10n.confirmDeleteRecords(widget.diaryIds.length),
                    ),
                    actions: <Widget>[
                      TextButton(
                        child: Text(l10n.cancel),
                        onPressed: () {
                          Navigator.pop(dialogContext);
                        },
                      ),
                      TextButton(
                        child: Text(l10n.delete),
                        onPressed: () async {
                          Navigator.pop(dialogContext);
                          await db.diaries
                              .deleteWhere((u) => u.id.isIn(widget.diaryIds));
                          if (context.mounted) Navigator.pop(context);
                        },
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
      body: AdaptiveFormSurface(
        maxWidth: 980,
        desktopActions: [
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(l10n.save),
          ),
        ],
        child: ListView(
          controller: scrollCtrl,
          children: [
            Autocomplete<String>(
              optionsMaxHeight: 300,
              optionsBuilder: (textEditingValue) {
                if (textEditingValue.text.isEmpty) return [];
                return _search(textEditingValue.text);
              },
              onSelected: (option) async {
                final food = await (db.foods.select()
                      ..where((tbl) => tbl.name.equals(option))
                      ..limit(1))
                    .getSingleOrNull();
                if (food == null) return;
                setState(() {
                  selectedFood = food;
                  newFood = false;
                });
              },
              fieldViewBuilder: (
                BuildContext context,
                TextEditingController textEditingController,
                FocusNode focusNode,
                VoidCallback onFieldSubmitted,
              ) {
                nameController = textEditingController;
                return TextFormField(
                  decoration: InputDecoration(
                    labelText: l10n.name,
                    hintText: oldNames,
                  ),
                  controller: textEditingController,
                  focusNode: focusNode,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (value) => setState(() {
                    newFood = true;
                    caloriesController.text = '';
                    kilojoulesController.text = '';
                    proteinController.text = '';
                  }),
                  onFieldSubmitted: (String value) {
                    if (settings.selectEntryOnSubmit) onFieldSubmitted();
                  },
                  textInputAction: TextInputAction.next,
                );
              },
            ),
            TextField(
              controller: quantityController,
              decoration: InputDecoration(
                label: Text(l10n.quantity),
                hintText: oldQuantities,
              ),
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              onTap: () => quantityController.selection = TextSelection(
                baseOffset: 0,
                extentOffset: quantityController.text.length,
              ),
              textInputAction: TextInputAction.next,
            ),
            DropdownButtonFormField<String>(
              initialValue: unit,
              decoration: InputDecoration(
                labelText: l10n.unit,
                hintText: oldUnits
                    ?.split(', ')
                    .map((value) => localizedUnit(l10n, value))
                    .join(', '),
              ),
              items: unitOptions.map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(localizedUnit(l10n, value)),
                );
              }).toList(),
              onChanged: (String? newValue) {
                setState(() {
                  unit = newValue!;
                });
              },
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: caloriesController,
                    decoration: InputDecoration(
                      labelText: l10n.calories,
                      hintText: oldCalories,
                    ),
                    onTap: () => selectAll(caloriesController),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (value) {
                      setState(() {
                        kilojoulesController.text = formatDisplayNumber(
                          context,
                          (parseDisplayNumber(context, value) ?? 0) * 4.184,
                          minimumFractionDigits: 2,
                          maximumFractionDigits: 2,
                        );
                      });
                    },
                    onSubmitted: (value) {
                      selectAll(proteinController);
                    },
                    textInputAction: TextInputAction.next,
                  ),
                ),
                if (unit != 'kilojoules') ...[
                  const SizedBox(width: 16.0),
                  Expanded(
                    child: TextField(
                      controller: kilojoulesController,
                      decoration: InputDecoration(
                        labelText: l10n.kilojoules,
                        hintText: oldKj,
                      ),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (value) {
                        setState(() {
                          caloriesController.text = formatDisplayNumber(
                            context,
                            (parseDisplayNumber(context, value) ?? 0) / 4.184,
                            minimumFractionDigits: 2,
                            maximumFractionDigits: 2,
                          );
                        });
                      },
                      onTap: () => selectAll(kilojoulesController),
                      textInputAction: TextInputAction.next,
                    ),
                  ),
                ],
              ],
            ),
            TextField(
              controller: proteinController,
              decoration: InputDecoration(
                labelText: l10n.protein,
                hintText: oldProtein,
              ),
              onTap: () => selectAll(proteinController),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: carbController,
                    decoration: InputDecoration(
                      labelText: l10n.carbs,
                      hintText: oldCarb,
                    ),
                    onTap: () => selectAll(carbController),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.next,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: fatController,
                    decoration: InputDecoration(
                      labelText: l10n.fat,
                      hintText: oldFat,
                    ),
                    onTap: () => selectAll(fatController),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.next,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: fiberController,
              decoration: InputDecoration(
                labelText: l10n.fiber,
                hintText: oldFiber,
              ),
              onTap: () => selectAll(fiberController),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.next,
            ),
            ListTile(
              title: Text(l10n.createdDate),
              subtitle: Text(
                formatDisplayDate(
                  context,
                  created ?? DateTime.now(),
                  settings.longDateFormat,
                ),
              ),
              onTap: () => pickDate(),
            ),
            SizedBox(height: navigationBottomClearance(context)),
          ],
        ),
      ),
      floatingActionButton: desktop
          ? null
          : Padding(
              padding: EdgeInsets.only(
                bottom: navigationBottomClearance(context),
              ),
              child: AnimatedFab(
                onTap: () => _save(),
                icon: Icons.save,
                label: l10n.save,
                scroll: scrollCtrl,
              ),
            ),
    );
  }
}
