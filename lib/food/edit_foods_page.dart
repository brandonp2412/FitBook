import 'package:drift/drift.dart';
import 'package:fit_book/animated_fab.dart';
import 'package:fit_book/bottom_nav.dart';
import 'package:fit_book/constants.dart';
import 'package:fit_book/database/database.dart';
import 'package:fit_book/l10n/l10n.dart';
import 'package:fit_book/main.dart';
import 'package:material_ui/material_ui.dart';

class EditFoodsPage extends StatefulWidget {
  const EditFoodsPage({super.key, required this.ids});

  final List<int> ids;

  @override
  State<EditFoodsPage> createState() => _EditFoodsPageState();
}

class _EditFoodsPageState extends State<EditFoodsPage> {
  final nameController = TextEditingController();
  final foodGroupController = TextEditingController();
  final caloriesController = TextEditingController();
  final kilojoulesController = TextEditingController();
  final fatGController = TextEditingController();
  final proteinGController = TextEditingController();
  final carbohydrateGController = TextEditingController();
  final servingSizeController = TextEditingController();
  final scrollCtrl = ScrollController();

  String? servingUnit;
  String? oldNames;

  @override
  void initState() {
    super.initState();
    (db.foods.select()..where((u) => u.id.isIn(widget.ids)))
        .get()
        .then((foods) {
      setState(() {
        oldNames = foods.map((food) => food.name).join(',');
      });
    });
  }

  void save() async {
    final food = FoodsCompanion(
      name: nameController.text.isNotEmpty
          ? Value(nameController.text)
          : const Value.absent(),
      foodGroup: foodGroupController.text.isNotEmpty
          ? Value(foodGroupController.text)
          : const Value.absent(),
      calories: caloriesController.text.isNotEmpty
          ? Value(double.parse(caloriesController.text))
          : const Value.absent(),
      proteinG: proteinGController.text.isNotEmpty
          ? Value(double.parse(proteinGController.text))
          : const Value.absent(),
      carbohydrateG: carbohydrateGController.text.isNotEmpty
          ? Value(double.parse(carbohydrateGController.text))
          : const Value.absent(),
      servingSize: servingSizeController.text.isNotEmpty
          ? Value(double.parse(servingSizeController.text))
          : const Value.absent(),
      servingUnit:
          servingUnit != null ? Value(servingUnit) : const Value.absent(),
    );
    await (db.foods.update()..where((u) => u.id.isIn(widget.ids))).write(food);
    if (mounted) Navigator.pop(context);
  }

  String snakeToSentenceCase(String input) {
    if (input.isEmpty) return input;

    return input
        .split('_')
        .map(
          (word) => word.isEmpty
              ? ''
              : '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final desktop = usesSideNavigation(context);
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.editFoodsCount(widget.ids.length)),
      ),
      body: AdaptiveFormSurface(
        maxWidth: 980,
        desktopActions: [
          FilledButton.icon(
            onPressed: save,
            icon: const Icon(Icons.save_outlined),
            label: Text(l10n.save),
          ),
        ],
        child: ListView(
          controller: scrollCtrl,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: context.l10n.name,
                hintText: oldNames,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: foodGroupController,
              decoration: InputDecoration(labelText: context.l10n.foodGroup),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: caloriesController,
              decoration: InputDecoration(labelText: context.l10n.calories),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: kilojoulesController,
              decoration: InputDecoration(labelText: context.l10n.kilojoules),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: fatGController,
              decoration: InputDecoration(labelText: context.l10n.fat),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: proteinGController,
              decoration: InputDecoration(labelText: context.l10n.protein),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: servingSizeController,
              decoration: InputDecoration(labelText: context.l10n.servingSize),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: servingUnit,
              decoration: InputDecoration(labelText: context.l10n.unit),
              items: unitOptions.map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(localizedUnit(context.l10n, value)),
                );
              }).toList(),
              onChanged: (String? newValue) {
                setState(() {
                  servingUnit = newValue!;
                });
              },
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
                onTap: () => save(),
                icon: Icons.save,
                label: context.l10n.save,
                scroll: scrollCtrl,
              ),
            ),
    );
  }
}
