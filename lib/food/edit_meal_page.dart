import 'package:cached_network_image/cached_network_image.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:fit_book/image_capture.dart';
import 'package:fit_book/animated_fab.dart';
import 'package:fit_book/bottom_nav.dart';
import 'package:fit_book/constants.dart';
import 'package:fit_book/database/database.dart';
import 'package:fit_book/empty_state.dart';
import 'package:fit_book/main.dart';
import 'package:fit_book/logging.dart';
import 'package:fit_book/l10n/l10n.dart';
import 'package:fit_book/settings/settings_state.dart';
import 'package:fit_book/utils.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

NumberFormat _mealNumberFormat(
  BuildContext context, {
  int maximumFractionDigits = 2,
  int minimumFractionDigits = 0,
}) =>
    NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag())
      ..maximumFractionDigits = maximumFractionDigits
      ..minimumFractionDigits = minimumFractionDigits;

double? _parseMealNumber(BuildContext context, String value) {
  final text = value.trim();
  if (text.isEmpty) return null;
  try {
    return _mealNumberFormat(context).parse(text).toDouble();
  } on FormatException {
    return null;
  }
}

class EditMealPage extends StatefulWidget {
  final int? id;

  const EditMealPage({super.key, this.id});

  @override
  State<EditMealPage> createState() => _EditMealPageState();
}

class _MealFoodEntry {
  final int foodId;
  final String foodName;
  final double? calories;
  final double? protein;
  final double servingSize;
  final String servingUnit;
  final TextEditingController quantityCtrl;
  String unit;

  _MealFoodEntry({
    required this.foodId,
    required this.foodName,
    this.calories,
    this.protein,
    double? servingSize,
    required this.servingUnit,
    required double quantity,
    required this.unit,
  })  : servingSize = servingSize ?? 100.0,
        quantityCtrl = TextEditingController(text: quantity.toString());
}

class _EditMealPageState extends State<EditMealPage> {
  final nameCtrl = TextEditingController();
  final scrollCtrl = ScrollController();
  List<_MealFoodEntry> mealFoods = [];
  bool loading = true;
  String? _imageFile;

  @override
  void initState() {
    super.initState();
    if (widget.id != null)
      _load();
    else
      setState(() => loading = false);
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    scrollCtrl.dispose();
    for (final e in mealFoods) {
      e.quantityCtrl.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final meal = await (db.meals.select()
          ..where((t) => t.id.equals(widget.id!)))
        .getSingle();
    final rows = await (db.mealFoods.select().join([
      innerJoin(db.foods, db.foods.id.equalsExp(db.mealFoods.food)),
    ])
          ..where(db.mealFoods.meal.equals(widget.id!)))
        .get();

    setState(() {
      nameCtrl.text = meal.name;
      _imageFile = meal.imageFile;
      final quantityFormatter = _mealNumberFormat(context);
      mealFoods = rows.map((row) {
        final mf = row.readTable(db.mealFoods);
        final food = row.readTable(db.foods);
        final entry = _MealFoodEntry(
          foodId: mf.food,
          foodName: food.name,
          calories: food.calories,
          protein: food.proteinG,
          servingSize: food.servingSize,
          servingUnit: food.servingUnit ?? 'grams',
          quantity: mf.quantity,
          unit: mf.unit,
        );
        entry.quantityCtrl.text = quantityFormatter.format(mf.quantity);
        return entry;
      }).toList();
      loading = false;
    });
  }

  Future<void> _save() async {
    final name = nameCtrl.text.trim();
    if (name.isEmpty) return;
    final quantities = mealFoods
        .map((entry) => _parseMealNumber(context, entry.quantityCtrl.text) ?? 1)
        .toList();

    int mealId;
    if (widget.id == null) {
      mealId = await db.meals.insertOne(
        MealsCompanion.insert(
          name: name,
          created: DateTime.now(),
          imageFile: Value(_imageFile),
        ),
      );
    } else {
      mealId = widget.id!;
      await (db.meals.update()..where((t) => t.id.equals(mealId))).write(
        MealsCompanion(name: Value(name), imageFile: Value(_imageFile)),
      );
    }

    await (db.mealFoods.delete()..where((t) => t.meal.equals(mealId))).go();
    for (var index = 0; index < mealFoods.length; index++) {
      final entry = mealFoods[index];
      await db.mealFoods.insertOne(
        MealFoodsCompanion.insert(
          meal: mealId,
          food: entry.foodId,
          quantity: quantities[index],
          unit: entry.unit,
        ),
      );
    }
    talker.info('Saved meal with ${mealFoods.length} foods');

    if (mounted) Navigator.pop(context);
  }

  Future<void> _pickImage() async {
    final path = await pickAndSaveImage(context, 'meal');
    if (path == null || !mounted) return;
    setState(() => _imageFile = path);
  }

  Future<void> _pickFood() async {
    Widget picker(BuildContext ctx) => _FoodPickerSheet(
          excludedIds: mealFoods.map((e) => e.foodId).toSet(),
          onPicked: (food) {
            if (mealFoods.any((e) => e.foodId == food.id)) return;
            setState(
              () => mealFoods.add(
                _MealFoodEntry(
                  foodId: food.id,
                  foodName: food.name,
                  calories: food.calories,
                  protein: food.proteinG,
                  servingSize: food.servingSize,
                  servingUnit: food.servingUnit ?? 'grams',
                  quantity: 1,
                  unit: 'serving',
                ),
              ),
            );
          },
        );
    if (usesSideNavigation(context)) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          child: SizedBox(
            width: 640,
            child: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: picker(ctx),
            ),
          ),
        ),
      );
    } else {
      await showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        showDragHandle: true,
        builder: picker,
      );
    }
  }

  double _entryCalories(_MealFoodEntry e) {
    final qty = _parseMealNumber(context, e.quantityCtrl.text) ?? 1;
    final qtyInGrams = switch (e.unit) {
      'serving' => qty * e.servingSize,
      'grams' || 'milliliters' => qty,
      'milligrams' => qty / 1000.0,
      'ounces' => qty * 28.35,
      'pounds' => qty * 453.592,
      'cups' => qty * 250.0,
      'tablespoons' => qty * 15.0,
      'teaspoons' => qty * 5.0,
      'liters' => qty * 1000.0,
      _ => qty,
    };
    return (e.calories ?? 0) * qtyInGrams / e.servingSize;
  }

  double _entryProtein(_MealFoodEntry e) {
    final qty = _parseMealNumber(context, e.quantityCtrl.text) ?? 1;
    final qtyInGrams = switch (e.unit) {
      'serving' => qty * e.servingSize,
      'grams' || 'milliliters' => qty,
      'milligrams' => qty / 1000.0,
      'ounces' => qty * 28.35,
      'pounds' => qty * 453.592,
      'cups' => qty * 250.0,
      'tablespoons' => qty * 15.0,
      'teaspoons' => qty * 5.0,
      'liters' => qty * 1000.0,
      _ => qty,
    };
    return (e.protein ?? 0) * qtyInGrams / e.servingSize;
  }

  double get _totalCalories =>
      mealFoods.fold(0, (sum, e) => sum + _entryCalories(e));

  double get _totalProtein =>
      mealFoods.fold(0, (sum, e) => sum + _entryProtein(e));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final desktop = usesSideNavigation(context);
    final wholeNumberFormatter = _mealNumberFormat(
      context,
      maximumFractionDigits: 0,
    );
    final totalCal = _totalCalories;
    final totalProt = _totalProtein;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.id == null ? l10n.createMeal : l10n.editMeal),
        bottom: mealFoods.isNotEmpty
            ? PreferredSize(
                preferredSize: const Size.fromHeight(40),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.local_fire_department,
                              size: 16,
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              l10n.kcalValue(
                                wholeNumberFormatter.format(totalCal),
                              ),
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: theme.colorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.tertiaryContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.fitness_center,
                              size: 16,
                              color: theme.colorScheme.onTertiaryContainer,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              l10n.proteinGramsValue(
                                wholeNumberFormatter.format(totalProt),
                              ),
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: theme.colorScheme.onTertiaryContainer,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : null,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : AdaptiveFormSurface(
              maxWidth: 980,
              desktopActions: [
                OutlinedButton.icon(
                  onPressed: _pickFood,
                  icon: const Icon(Icons.add),
                  label: Text(l10n.addFood),
                ),
                FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(l10n.save),
                ),
              ],
              child: ListView.builder(
                controller: scrollCtrl,
                padding: EdgeInsets.only(
                  bottom: desktop ? 0 : navigationBottomClearance(context),
                ),
                itemCount: 2 +
                    (mealFoods.isEmpty
                        ? 1
                        : mealFoods.length + (desktop ? 0 : 1)),
                itemBuilder: (ctx, i) {
                  if (i == 0)
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: TextField(
                        controller: nameCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.name,
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                          border: const OutlineInputBorder(),
                        ),
                        onChanged: (_) => setState(() {}),
                        textCapitalization: TextCapitalization.sentences,
                        autofocus: widget.id == null,
                        textInputAction: TextInputAction.done,
                      ),
                    );
                  if (i == 1) {
                    if (_imageFile != null)
                      return Stack(
                        alignment: Alignment.topRight,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: storedImage(
                                _imageFile!,
                                cacheWidth: (MediaQuery.sizeOf(context).width *
                                        MediaQuery.devicePixelRatioOf(
                                          context,
                                        ))
                                    .round(),
                                height: 160,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Center(
                                  child: Icon(Icons.broken_image_outlined),
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(0, 4, 4, 0),
                            child: IconButton.filled(
                              icon: const Icon(Icons.close),
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.black.withValues(
                                  alpha: 0.5,
                                ),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () =>
                                  setState(() => _imageFile = null),
                            ),
                          ),
                        ],
                      );
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.image),
                        label: Text(l10n.addImage),
                        onPressed: _pickImage,
                      ),
                    );
                  }
                  if (mealFoods.isEmpty)
                    return SizedBox(
                      height: 320,
                      child: AppEmptyState(
                        icon: Icons.restaurant_menu_rounded,
                        title: l10n.noFoodsInMeal,
                        message: l10n.addFoodToMealHint,
                        actionLabel: l10n.addFood,
                        actionIcon: Icons.add_rounded,
                        onAction: _pickFood,
                      ),
                    );
                  if (i == mealFoods.length + 2)
                    return Center(
                      child: TextButton.icon(
                        onPressed: _pickFood,
                        icon: const Icon(Icons.add),
                        label: Text(l10n.addFood),
                      ),
                    );
                  final idx = i - 2;
                  return _FoodEntryCard(
                    entry: mealFoods[idx],
                    onRemove: () => setState(() => mealFoods.removeAt(idx)),
                    onChanged: () => setState(() {}),
                  );
                },
              ),
            ),
      floatingActionButton: desktop
          ? null
          : Padding(
              padding: EdgeInsets.only(
                bottom: navigationBottomClearance(context),
              ),
              child: AnimatedFab(
                onTap: _save,
                label: l10n.save,
                icon: Icons.save,
                scroll: scrollCtrl,
              ),
            ),
    );
  }
}

class _FoodEntryCard extends StatelessWidget {
  final _MealFoodEntry entry;
  final VoidCallback onRemove;
  final VoidCallback onChanged;

  const _FoodEntryCard({
    required this.entry,
    required this.onRemove,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final calorieFormatter = _mealNumberFormat(
      context,
      maximumFractionDigits: 0,
    );
    final proteinFormatter = _mealNumberFormat(
      context,
      maximumFractionDigits: 1,
      minimumFractionDigits: 1,
    );
    final qty = _parseMealNumber(context, entry.quantityCtrl.text) ?? 1;
    final qtyInGrams = switch (entry.unit) {
      'serving' => qty * entry.servingSize,
      'grams' || 'milliliters' => qty,
      'milligrams' => qty / 1000.0,
      'ounces' => qty * 28.35,
      'pounds' => qty * 453.592,
      'cups' => qty * 250.0,
      'tablespoons' => qty * 15.0,
      'teaspoons' => qty * 5.0,
      'liters' => qty * 1000.0,
      _ => qty,
    };
    final cal = (entry.calories ?? 0) * qtyInGrams / entry.servingSize;
    final prot = (entry.protein ?? 0) * qtyInGrams / entry.servingSize;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      elevation: 0,
      color: colorScheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.restaurant,
                    size: 20,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    entry.foodName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  tooltip: l10n.remove,
                  visualDensity: VisualDensity.compact,
                  color: colorScheme.onSurfaceVariant,
                  onPressed: onRemove,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                SizedBox(
                  width: 76,
                  child: TextField(
                    controller: entry.quantityCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onTap: () => selectAll(entry.quantityCtrl),
                    onChanged: (_) => onChanged(),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall,
                    decoration: InputDecoration(
                      isDense: true,
                      filled: true,
                      fillColor: colorScheme.surface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: colorScheme.outlineVariant,
                        ),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    height: 42,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: colorScheme.outlineVariant),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: unitOptions.contains(entry.unit)
                            ? entry.unit
                            : unitOptions.first,
                        isExpanded: true,
                        isDense: true,
                        borderRadius: BorderRadius.circular(12),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurface,
                        ),
                        items: unitOptions
                            .map(
                              (u) => DropdownMenuItem(
                                value: u,
                                child: Text(localizedUnit(l10n, u)),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          entry.unit = v!;
                          onChanged();
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        l10n.kcalValue(calorieFormatter.format(cal)),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if ((entry.protein ?? 0) > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 4, left: 4),
                        child: Text(
                          l10n.proteinGramsValue(proteinFormatter.format(prot)),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.tertiary,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FoodPickerSheet extends StatefulWidget {
  final Function(Food) onPicked;
  final Set<int> excludedIds;

  const _FoodPickerSheet({required this.onPicked, required this.excludedIds});

  @override
  State<_FoodPickerSheet> createState() => _FoodPickerSheetState();
}

class _FoodPickerSheetState extends State<_FoodPickerSheet> {
  final searchCtrl = TextEditingController();
  late Stream<List<Food>> stream;

  @override
  void initState() {
    super.initState();
    _setStream();
  }

  @override
  void dispose() {
    searchCtrl.dispose();
    super.dispose();
  }

  void _setStream() {
    var q = db.foods.select()
      ..orderBy([
        (t) => OrderingTerm(expression: t.favorite, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.created, mode: OrderingMode.desc),
      ])
      ..limit(100);
    if (widget.excludedIds.isNotEmpty)
      q = q..where((t) => t.id.isNotIn(widget.excludedIds));
    if (searchCtrl.text.isNotEmpty)
      q = q..where((t) => t.name.contains(searchCtrl.text.toLowerCase()));
    setState(() => stream = q.watch());
  }

  Widget _thumbnail(Food food, bool showImages) {
    final theme = Theme.of(context);
    final placeholder = Icon(
      Icons.restaurant,
      size: 22,
      color: theme.colorScheme.onPrimaryContainer,
    );

    Widget content = placeholder;
    if (showImages && food.imageFile?.isNotEmpty == true)
      content = storedImage(
        food.imageFile!,
        cacheWidth: (44 * MediaQuery.devicePixelRatioOf(context)).round(),
        width: 44,
        height: 44,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      );
    else if (showImages && food.smallImage?.isNotEmpty == true)
      content = CachedNetworkImage(
        imageUrl: food.smallImage!,
        memCacheWidth: (44 * MediaQuery.devicePixelRatioOf(context)).round(),
        width: 44,
        height: 44,
        fit: BoxFit.cover,
        errorWidget: (_, __, ___) => placeholder,
      );

    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: content,
    );
  }

  @override
  Widget build(BuildContext context) {
    final showImages = context.watch<SettingsState>().value.showImages;
    final l10n = context.l10n;
    final calorieFormatter = _mealNumberFormat(
      context,
      maximumFractionDigits: 0,
    );
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.75,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: searchCtrl,
              autofocus: true,
              onChanged: (_) => _setStream(),
              decoration: InputDecoration(
                hintText: l10n.searchFoods,
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Food>>(
              stream: stream,
              builder: (ctx, snap) {
                final foods = snap.data ?? [];
                if (foods.isEmpty) {
                  final hasQuery = searchCtrl.text.trim().isNotEmpty;
                  return AppEmptyState(
                    icon: Icons.search_off_rounded,
                    title: l10n.noFoodsFound,
                    message: hasQuery
                        ? l10n.nothingMatchesSearch(searchCtrl.text.trim())
                        : l10n.addFoodsToLibraryFirst,
                    actionLabel: hasQuery ? l10n.clearSearch : null,
                    actionIcon: Icons.close_rounded,
                    onAction: hasQuery
                        ? () {
                            searchCtrl.clear();
                            _setStream();
                          }
                        : null,
                  );
                }
                return ListView.builder(
                  itemCount: foods.length,
                  itemBuilder: (ctx, i) {
                    final food = foods[i];
                    return ListTile(
                      leading: _thumbnail(food, showImages),
                      title: Text(food.name),
                      subtitle: Text(
                        l10n.caloriesPer100gValue(
                          calorieFormatter.format(food.calories ?? 0),
                        ),
                      ),
                      onTap: () {
                        widget.onPicked(food);
                        Navigator.pop(ctx);
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
