import 'package:openfoodfacts/openfoodfacts.dart' show Nutrient;
import 'package:fit_book/food/off_submission_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:drift/drift.dart' hide Table;
import 'package:fit_book/image_capture.dart';
import 'package:fit_book/animated_fab.dart';
import 'package:fit_book/bottom_nav.dart';
import 'package:fit_book/constants.dart';
import 'package:fit_book/main.dart';
import 'package:fit_book/diary/repeat_entry_page.dart';
import 'package:fit_book/diary/repeat_entries.dart';
import 'package:fit_book/logging.dart';
import 'package:fit_book/l10n/l10n.dart';
import 'package:fit_book/scan_barcode.dart';
import 'package:fit_book/search_open_food_facts.dart';
import 'package:fit_book/settings/settings_state.dart';
import 'package:fit_book/utils.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../database/database.dart';

enum _ResultType { food, meal, openFoodFacts }

class _SearchResult {
  final _ResultType type;
  final String name;
  final Food? food;
  final Meal? meal;

  _SearchResult.food(Food f)
      : type = _ResultType.food,
        name = f.name,
        food = f,
        meal = null;

  _SearchResult.meal(Meal m)
      : type = _ResultType.meal,
        name = m.name,
        food = null,
        meal = m;

  _SearchResult.openFoodFacts(String term)
      : type = _ResultType.openFoodFacts,
        name = term,
        food = null,
        meal = null;
}

typedef DiaryEditorEntry = ({Diary entry, Food? food, Meal? meal});

class EditDiaryPage extends StatefulWidget {
  final int? id;
  final DiaryEditorEntry? initialEntry;
  final Food? initialFood;
  final String? initialBarcode;
  final String? initialName;
  final String? scannedBarcode;

  const EditDiaryPage({
    super.key,
    this.id,
    this.initialEntry,
    this.initialFood,
    this.initialBarcode,
    this.initialName,
    this.scannedBarcode,
  });

  static Future<DiaryEditorEntry> loadEntry(int id) async {
    final row = await (db.diaries.select().join([
      leftOuterJoin(db.foods, db.diaries.food.equalsExp(db.foods.id)),
      leftOuterJoin(db.meals, db.diaries.meal.equalsExp(db.meals.id)),
    ])
          ..where(db.diaries.id.equals(id)))
        .getSingle();
    return (
      entry: row.readTable(db.diaries),
      food: row.readTableOrNull(db.foods),
      meal: row.readTableOrNull(db.meals),
    );
  }

  @override
  State<EditDiaryPage> createState() => _EditDiaryPageState();
}

class _EditDiaryPageState extends State<EditDiaryPage> {
  final nameController = TextEditingController();
  final quantity = TextEditingController(text: "100");
  final calories = TextEditingController(text: "0");
  final kilojoules = TextEditingController(text: "0");
  final protein = TextEditingController(text: "0");
  final carb = TextEditingController(text: "0");
  final fat = TextEditingController(text: "0");
  final fiber = TextEditingController(text: "0");
  final quantityNode = FocusNode();
  final caloriesNode = FocusNode();
  final barcode = TextEditingController();
  final scrollCtrl = ScrollController();
  bool _transitionListenerAdded = false;
  late final Stream<RepeatEntry?>? _repeatStream =
      widget.id == null ? null : watchEntryRepeat(db, widget.id!);

  late var settings = context.read<SettingsState>().value;
  late var unit = settings.entryUnit;

  DateTime? created;
  bool foodDirty = false;
  bool _creatingFood = false;
  late bool _loadingEntry = widget.id != null && widget.initialEntry == null;
  late bool _lookingUpBarcode = widget.scannedBarcode != null;
  Food? selectedFood;
  FoodsCompanion? _scannedFoodDraft;

  double get _foodServingSize =>
      selectedFood?.servingSize ?? _scannedFoodDraft?.servingSize.value ?? 100;
  String get _foodServingUnit =>
      selectedFood?.servingUnit ??
      _scannedFoodDraft?.servingUnit.value ??
      settings.foodUnit;
  int? _selectedMealId;
  String? imageFile;
  String? bigImage;
  List<_SearchResult> searchResults = [];
  int _searchGeneration = 0;

  NumberFormat get formatter => NumberFormat.decimalPattern(
        localizationsFromPreference(settings.locale).localeName,
      )..maximumFractionDigits = 2;

  double _mealCalsPerServing = 0;
  double _mealProteinPerServing = 0;
  double _mealCarbPerServing = 0;
  double _mealFatPerServing = 0;
  double _mealFiberPerServing = 0;

  double _num(TextEditingController c) {
    return formatter.tryParse(c.text)?.toDouble() ?? 0.0;
  }

  double get _entryServings {
    final q = _num(quantity);
    if (q == 0) return 0;
    final s = _foodServingSize;
    if (s == 0) return 0;
    if (unit == 'serving') return q;
    return q / s;
  }

  double get entryCalories => _num(calories) * _entryServings;
  double get entryProtein => _num(protein) * _entryServings;
  double get entryCarb => _num(carb) * _entryServings;
  double get entryFat => _num(fat) * _entryServings;
  double get entryFiber => _num(fiber) * _entryServings;
  double get entryKJ => entryCalories * 4.184;

  Widget totalCell({required String label, required String value}) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      child: Text(_lookingUpBarcode ? '…' : value),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_transitionListenerAdded) {
      _transitionListenerAdded = true;
      final animation = ModalRoute.of(context)?.animation;
      if (animation == null || animation.status == AnimationStatus.completed) {
      } else {
        animation.addStatusListener(_onRouteAnimation);
      }
    }
  }

  void _onRouteAnimation(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      ModalRoute.of(context)
          ?.animation
          ?.removeStatusListener(_onRouteAnimation);
    }
  }

  @override
  void initState() {
    super.initState();
    if (unit == 'serving') quantity.text = '1';

    final scannedBarcode = widget.scannedBarcode;
    if (scannedBarcode != null) {
      _scheduleScannedFoodLookup(scannedBarcode);
      return;
    }

    final initialName = widget.initialName?.trim();
    if (widget.id == null &&
        widget.initialFood == null &&
        initialName?.isNotEmpty == true) {
      nameController.text = initialName!;
      _creatingFood = true;
      foodDirty = true;
    }
    if (widget.id == null) _performSearch('');

    if (widget.initialFood != null) {
      barcode.text = widget.initialFood!.barcode ?? '';
      _applyFood(widget.initialFood!);
    } else if (widget.initialBarcode != null) {
      barcode.text = widget.initialBarcode!;
      _creatingFood = true;
      foodDirty = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) toast(context, context.l10n.barcodeNotFoundSaveToInsert);
      });
    }

    if (widget.id == null) return;

    final initialEntry = widget.initialEntry;
    if (initialEntry != null) {
      _initializeEntry(initialEntry);
    } else {
      EditDiaryPage.loadEntry(widget.id!).then((entry) {
        if (!mounted) return;
        setState(() {
          _initializeEntry(entry);
          _loadingEntry = false;
        });
      });
    }
  }

  void _initializeEntry(DiaryEditorEntry data) {
    final entry = data.entry;
    quantity.text = formatter.format(entry.quantity);
    created = entry.created;
    unit = entry.unit;

    final meal = data.meal;
    if (meal != null) {
      _selectedMealId = meal.id;
      nameController.text = meal.name;
      imageFile = meal.imageFile;
      _loadMealNutrients(meal.id);
      return;
    }

    final food = data.food;
    if (food == null) return;
    imageFile = food.imageFile;
    bigImage = food.bigImage;
    barcode.text = food.barcode ?? "";
    nameController.text = food.name;
    selectedFood = food;
    calories.text =
        food.calories != null ? formatter.format(food.calories!) : "0";
    protein.text =
        food.proteinG != null ? formatter.format(food.proteinG!) : "0";
    carb.text = food.carbohydrateG != null
        ? formatter.format(food.carbohydrateG!)
        : "0";
    fat.text = food.fatG != null ? formatter.format(food.fatG!) : "0";
    fiber.text = food.fiberG != null ? formatter.format(food.fiberG!) : "0";
    kilojoules.text =
        food.calories != null ? formatter.format(food.calories! * 4.184) : "0";
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  Future<void> _performSearch(String term) async {
    final generation = ++_searchGeneration;
    final foods = await (db.foods.select()
          ..where(
            (f) => term.isEmpty
                ? const Constant(true)
                : f.name.contains(term.toLowerCase()),
          )
          ..orderBy([
            (f) => OrderingTerm(
                  expression: f.favorite,
                  mode: OrderingMode.desc,
                ),
            (f) => OrderingTerm.desc(
                  subqueryExpression<DateTime>(
                    db.diaries.selectOnly()
                      ..addColumns([db.diaries.created.max()])
                      ..where(db.diaries.food.equalsExp(f.id)),
                  ),
                ),
            (f) => OrderingTerm.asc(f.id),
          ])
          ..limit(20))
        .get();

    final meals = await (db.meals.select()
          ..where(
            (m) => term.isEmpty
                ? const Constant(true)
                : m.name.contains(term.toLowerCase()),
          )
          ..orderBy([
            (m) => OrderingTerm(
                  expression: m.favorite,
                  mode: OrderingMode.desc,
                ),
          ])
          ..limit(10))
        .get();

    final results = <_SearchResult>[
      ...meals.map((m) => _SearchResult.meal(m)),
      ...foods.map((f) => _SearchResult.food(f)),
    ];

    if (term.isNotEmpty) {
      results.add(_SearchResult.openFoodFacts(term));
    }

    if (!mounted || generation != _searchGeneration) return;
    setState(() {
      searchResults = results;
    });
  }

  /// Loads the component foods of [mealId] and computes per-serving nutrient
  /// totals, accounting for each food's quantity and unit within the meal.
  Future<void> _loadMealNutrients(int mealId) async {
    final rows = await (db.mealFoods.select().join([
      innerJoin(db.foods, db.foods.id.equalsExp(db.mealFoods.food)),
    ])
          ..where(db.mealFoods.meal.equals(mealId)))
        .get();

    var cals = 0.0;
    var prot = 0.0;
    var carbs = 0.0;
    var fat = 0.0;
    var fiber = 0.0;

    for (final row in rows) {
      final mf = row.readTable(db.mealFoods);
      final food = row.readTable(db.foods);
      final servingSize = food.servingSize ?? 100.0;
      final qtyInGrams = switch (mf.unit) {
        'serving' => mf.quantity * servingSize,
        'grams' || 'milliliters' => mf.quantity,
        'milligrams' => mf.quantity / 1000.0,
        'ounces' => mf.quantity * 28.35,
        'pounds' => mf.quantity * 453.592,
        'cups' => mf.quantity * 250.0,
        'tablespoons' => mf.quantity * 15.0,
        'teaspoons' => mf.quantity * 5.0,
        'liters' => mf.quantity * 1000.0,
        _ => mf.quantity,
      };
      final ratio = qtyInGrams / servingSize;
      cals += (food.calories ?? 0) * ratio;
      prot += (food.proteinG ?? 0) * ratio;
      carbs += (food.carbohydrateG ?? 0) * ratio;
      fat += (food.fatG ?? 0) * ratio;
      fiber += (food.fiberG ?? 0) * ratio;
    }

    if (!mounted) return;
    setState(() {
      _mealCalsPerServing = cals;
      _mealProteinPerServing = prot;
      _mealCarbPerServing = carbs;
      _mealFatPerServing = fat;
      _mealFiberPerServing = fiber;
    });
  }

  void _applyMeal(Meal meal) {
    setState(() {
      _creatingFood = false;
      _selectedMealId = meal.id;
      selectedFood = null;
      _scannedFoodDraft = null;
      nameController.text = meal.name;
      imageFile = meal.imageFile;
      unit = 'serving';
      quantity.text = '1';
    });
    _loadMealNutrients(meal.id);
    quantityNode.requestFocus();
    selectAll(quantity);
  }

  Future<void> _openRepeatConfiguration(RepeatEntry? rule) async {
    if (_selectedMealId == null && selectedFood == null) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    final scheduled = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => RepeatEntryPage(
          foodId: rule?.food ?? selectedFood?.id,
          mealId: rule?.meal ?? _selectedMealId,
          quantity: rule?.quantity ??
              formatter.tryParse(quantity.text)?.toDouble() ??
              1.0,
          unit: rule?.unit ?? unit,
          entryName: nameController.text,
          sourceDiaryId: widget.id,
          rule: rule,
          initialDate: created ?? DateTime.now(),
        ),
      ),
    );
    if (scheduled == true && mounted) {
      talker.info('Scheduled recurring diary entry');
    }
  }

  Future<void> _loadScannedFood(String scannedBarcode) async {
    BarcodeScanResult? result;
    try {
      result = await resolveScannedBarcode(context, scannedBarcode);
    } catch (error, stackTrace) {
      talker.handle(error, stackTrace, 'Diary barcode lookup failed');
    }
    if (!mounted || ModalRoute.of(context)?.isActive == false) return;

    setState(() => _lookingUpBarcode = false);
    _applyBarcodeResult(result ?? BarcodeScanResult.barcode(scannedBarcode));
  }

  void _applyBarcodeResult(BarcodeScanResult result) {
    final food = result.food;
    final draft = result.draft;
    final scannedBarcode = result.barcode;
    if (food != null) {
      barcode.text = food.barcode ?? '';
      _applyFood(food);
    } else if (draft != null) {
      _applyFoodDraft(draft);
    } else if (scannedBarcode != null) {
      barcode.text = scannedBarcode;
      selectedFood = null;
      _scannedFoodDraft = null;
      for (final controller in _nutritionControllers) {
        controller.text = '0';
      }
      _startCreatingFood();
      toast(context, context.l10n.barcodeNotFoundSaveToInsert);
    }
  }

  Future<void> _scanFood() async {
    final scannedBarcode = await captureBarcode(context);
    if (!mounted || scannedBarcode == null) return;
    setState(() => _lookingUpBarcode = true);
    _scheduleScannedFoodLookup(scannedBarcode);
  }

  List<TextEditingController> get _nutritionControllers =>
      [calories, kilojoules, protein, carb, fat, fiber];

  void _scheduleScannedFoodLookup(String scannedBarcode) {
    barcode.text = scannedBarcode;
    for (final controller in _nutritionControllers) {
      controller.clear();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadScannedFood(scannedBarcode);
    });
  }

  void _applyFood(Food food, {double? lastQuantity, String? lastUnit}) {
    _applyFoodValues(
      food.toCompanion(false),
      savedFood: food,
      lastQuantity: lastQuantity,
      lastUnit: lastUnit,
    );
  }

  void _applyFoodDraft(FoodsCompanion draft) {
    barcode.text = draft.barcode.value ?? '';
    _applyFoodValues(draft);
  }

  void _applyFoodValues(
    FoodsCompanion values, {
    Food? savedFood,
    double? lastQuantity,
    String? lastUnit,
  }) {
    String format(double? value) => formatter.format(value ?? 0);

    setState(() {
      _creatingFood = savedFood == null;
      foodDirty = _creatingFood;
      selectedFood = savedFood;
      _scannedFoodDraft = _creatingFood ? values : null;
      imageFile = values.imageFile.value;
      bigImage = values.bigImage.value;
      nameController.text = values.name.value;
      calories.text = format(values.calories.value);
      protein.text = format(values.proteinG.value);
      carb.text = format(values.carbohydrateG.value);
      fat.text = format(values.fatG.value);
      fiber.text = format(values.fiberG.value);
      kilojoules.text = format((values.calories.value ?? 0) * 4.184);
      if (lastQuantity != null) quantity.text = formatter.format(lastQuantity);
      if (lastUnit != null) unit = lastUnit;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      quantityNode.requestFocus();
      selectAll(quantity);
    });
  }

  void _startCreatingFood() {
    nameController.text = nameController.text.trim();
    setState(() {
      _creatingFood = true;
      foodDirty = true;
    });
  }

  void _clearSelection() {
    setState(() {
      selectedFood = null;
      _scannedFoodDraft = null;
      _selectedMealId = null;
      _creatingFood = false;
      foodDirty = false;
      nameController.clear();
      barcode.clear();
      imageFile = null;
      bigImage = null;
      if (widget.id == null) {
        unit = settings.entryUnit;
        quantity.text = unit == 'serving' ? '1' : '100';
      }
      for (final controller in _nutritionControllers) {
        controller.text = '0';
      }
    });
    _performSearch('');
  }

  Future<void> _onResultTap(_SearchResult result) async {
    if (result.type == _ResultType.openFoodFacts) {
      final selection = await Navigator.of(context).push<BarcodeScanResult>(
        MaterialPageRoute(
          builder: (context) => SearchOpenFoodFacts(terms: result.name),
        ),
      );
      if (!mounted || selection == null) return;
      _applyBarcodeResult(selection);
      return;
    }

    if (result.type == _ResultType.meal) {
      _applyMeal(result.meal!);
      return;
    }

    final food = result.food!;
    final lastEntry = await (db.diaries.select()
          ..where((u) => u.food.equals(food.id))
          ..orderBy([
            (u) => OrderingTerm(
                  expression: u.created,
                  mode: OrderingMode.desc,
                ),
          ])
          ..limit(1))
        .getSingleOrNull();

    _applyFood(
      food,
      lastQuantity: lastEntry?.quantity,
      lastUnit: lastEntry?.unit,
    );
  }

  Future<int> _saveFood() async {
    final draft = _scannedFoodDraft;
    double? readNutrient(TextEditingController controller, double? original) {
      if (draft != null && controller.text == formatter.format(original ?? 0)) {
        return original;
      }
      return formatter.tryParse(controller.text)?.toDouble();
    }

    final food = (draft ?? const FoodsCompanion()).copyWith(
      calories: Value(readNutrient(calories, draft?.calories.value)),
      proteinG: Value(readNutrient(protein, draft?.proteinG.value)),
      carbohydrateG: Value(readNutrient(carb, draft?.carbohydrateG.value)),
      fatG: Value(readNutrient(fat, draft?.fatG.value)),
      fiberG: Value(readNutrient(fiber, draft?.fiberG.value)),
      barcode: Value(normalizeBarcode(barcode.text)),
      imageFile: Value(imageFile),
    );

    if (selectedFood?.name != nameController.text) {
      return db.foods.insertOne(
        food.copyWith(
          name: Value(nameController.text),
          favorite: Value(settings.favoriteNew),
          servingSize: Value(_foodServingSize),
          servingUnit: Value(_foodServingUnit),
          created: Value(DateTime.now()),
        ),
      );
    }

    final id = selectedFood!.id;
    await (db.foods.update()..where((u) => u.id.equals(id))).write(food);
    return id;
  }

  Future<void> pickDate() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: created,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (pickedDate != null) pickTime(pickedDate);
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

  bool _saving = false;

  Future<void> save() async {
    if (_saving || _lookingUpBarcode) return;
    _saving = true;
    try {
      await _save();
    } finally {
      _saving = false;
    }
  }

  Future<void> _save() async {
    final qty = formatter.tryParse(quantity.text)?.toDouble() ?? 1.0;
    final date = created ?? DateTime.now();

    if (_selectedMealId != null) {
      if (foodDirty) {
        await (db.meals.update()
              ..where((meal) => meal.id.equals(_selectedMealId!)))
            .write(MealsCompanion(imageFile: Value(imageFile)));
      }

      if (widget.id == null)
        await db.into(db.diaries).insert(
              DiariesCompanion.insert(
                meal: Value(_selectedMealId!),
                created: date,
                quantity: qty,
                unit: unit,
              ),
            );
      else
        await (db.update(
          db.diaries,
        )..where((u) => u.id.equals(widget.id!)))
            .write(
          DiariesCompanion(
            meal: Value(_selectedMealId!),
            food: const Value(null),
            created: Value(date),
            quantity: Value(qty),
            unit: Value(unit),
          ),
        );
      if (!mounted) return;
      Navigator.pop(context);
      talker.info(
        widget.id == null
            ? 'Created meal diary entry'
            : 'Updated meal diary entry',
      );
      return;
    }

    if (_creatingFood && nameController.text.trim().isEmpty) return;
    if (_creatingFood) nameController.text = nameController.text.trim();
    await db.transaction(() async {
      final foodId = foodDirty ? await _saveFood() : selectedFood!.id;
      if (widget.id == null)
        await db.into(db.diaries).insert(
              DiariesCompanion.insert(
                food: Value(foodId),
                created: date,
                quantity: qty,
                unit: unit,
              ),
            );
      else
        await (db.update(
          db.diaries,
        )..where((u) => u.id.equals(widget.id!)))
            .write(
          DiariesCompanion(
            food: Value(foodId),
            meal: const Value(null),
            created: Value(date),
            quantity: Value(qty),
            unit: Value(unit),
          ),
        );
    });
    talker.info(
      widget.id == null
          ? 'Created food diary entry'
          : 'Updated food diary entry',
    );
    if (!mounted) return;
    Navigator.pop(context);
  }

  void setImage({ImageSource? source}) async {
    final destPath = await pickAndSaveImage(context, 'diary', source: source);
    if (destPath == null || !mounted) return;
    setState(() {
      imageFile = destPath;
      foodDirty = true;
    });
  }

  Widget _buildResultLeading(_SearchResult result) {
    if (result.type == _ResultType.openFoodFacts)
      return const SizedBox(
        width: 48,
        height: 48,
        child: Center(child: Icon(Icons.search)),
      );

    if (result.type == _ResultType.meal) {
      final imageFile = result.meal!.imageFile;
      if (settings.showImages && imageFile?.isNotEmpty == true) {
        return SizedBox(
          height: 48,
          width: 48,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: storedImage(
              imageFile!,
              cacheWidth: (48 * MediaQuery.devicePixelRatioOf(context)).round(),
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Center(
                child: Icon(
                  Icons.restaurant,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          ),
        );
      }
      return SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: Icon(
            Icons.restaurant,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      );
    }

    final food = result.food!;
    if (settings.showImages && food.imageFile?.isNotEmpty == true)
      return SizedBox(
        height: 48,
        width: 48,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: storedImage(
            food.imageFile!,
            cacheWidth: (48 * MediaQuery.devicePixelRatioOf(context)).round(),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
        ),
      );
    if (settings.showImages &&
        (food.smallImage?.isNotEmpty == true ||
            food.bigImage?.isNotEmpty == true))
      return SizedBox(
        height: 48,
        width: 48,
        child: CachedNetworkImage(
          imageUrl: food.bigImage ?? food.smallImage!,
          memCacheWidth: (48 * MediaQuery.devicePixelRatioOf(context)).round(),
        ),
      );
    return const SizedBox(
      width: 48,
      height: 48,
      child: Center(child: Icon(Icons.food_bank_outlined)),
    );
  }

  @override
  Widget build(BuildContext context) {
    settings = context.watch<SettingsState>().value;
    final l10n = context.l10n;
    if (_loadingEntry) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.editDiaryEntry)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final shortUnit = getShortUnit(
      _foodServingUnit,
    );
    final servingSize = _foodServingSize;
    final showList = !_lookingUpBarcode &&
        selectedFood == null &&
        _selectedMealId == null &&
        !_creatingFood;
    final desktop = usesSideNavigation(context);
    final hasBottomNav = !desktop &&
        Navigator.of(context) != Navigator.of(context, rootNavigator: true);
    final canSave = !_lookingUpBarcode &&
        (selectedFood != null ||
            _selectedMealId != null ||
            (_creatingFood && nameController.text.trim().isNotEmpty));
    final showSave = canSave ||
        (!_lookingUpBarcode && _creatingFood && barcode.text.isNotEmpty);
    final hasEditableImage =
        bigImage?.isNotEmpty == true || imageFile?.isNotEmpty == true;

    InputDecoration nutritionDecoration(String label) => InputDecoration(
          floatingLabelBehavior:
              _lookingUpBarcode ? FloatingLabelBehavior.always : null,
          labelText: _lookingUpBarcode
              ? label
              : l10n.nutritionPerAmountUnit(
                  label,
                  formatter.format(servingSize),
                  shortUnit,
                ),
          hintText: _lookingUpBarcode ? '…' : null,
        );

    Widget imagePreview() {
      if (_lookingUpBarcode) {
        return SizedBox(
          height: desktop ? 220 : 200,
          width: double.infinity,
          child: const ClipRRect(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            child: _FoodImageLoading(),
          ),
        );
      }
      return InkWell(
        onTap: () => showImageOptionsSheet(
          context: context,
          onReplace: setImage,
          onCamera: supportsCameraCapture
              ? () => setImage(source: ImageSource.camera)
              : null,
          onDelete: () => setState(() {
            imageFile = null;
            bigImage = null;
            foodDirty = true;
          }),
        ),
        child: SizedBox(
          height: desktop ? 220 : 200,
          width: double.infinity,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: imageFile != null
                ? storedImage(
                    imageFile!,
                    fit: BoxFit.cover,
                    cacheWidth: (MediaQuery.sizeOf(context).width *
                            MediaQuery.devicePixelRatioOf(context))
                        .round(),
                    errorBuilder: (context, error, stackTrace) {
                      return TextButton.icon(
                        onPressed: setImage,
                        label: Text(l10n.imageError),
                        icon: const Icon(Icons.error),
                      );
                    },
                  )
                : CachedNetworkImage(
                    imageUrl: bigImage!,
                    memCacheWidth: (MediaQuery.sizeOf(context).width *
                            MediaQuery.devicePixelRatioOf(context))
                        .round(),
                    fit: BoxFit.cover,
                    placeholder: (_, __) => const _FoodImageLoading(),
                    errorWidget: (_, __, ___) => const SizedBox.expand(),
                  ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          switch (true) {
            _ when widget.id != null => l10n.editDiaryEntry,
            _ => _creatingFood ? l10n.addFoodToDiary : l10n.addDiaryEntry
          },
        ),
        actions: [
          if (widget.id != null)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () async {
                await showDialog(
                  context: context,
                  builder: (BuildContext dialogContext) {
                    return AlertDialog(
                      title: Text(dialogContext.l10n.confirmDelete),
                      content: Text(
                        dialogContext.l10n.confirmDeleteDiaryEntry(
                          selectedFood?.name ?? nameController.text,
                        ),
                      ),
                      actions: <Widget>[
                        TextButton(
                          child: Text(dialogContext.l10n.cancel),
                          onPressed: () => Navigator.pop(dialogContext),
                        ),
                        TextButton(
                          child: Text(dialogContext.l10n.delete),
                          onPressed: () async {
                            Navigator.pop(dialogContext);
                            await db.diaries.deleteWhere(
                              (tbl) => tbl.id.equals(widget.id!),
                            );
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
          if (showSave)
            FilledButton.icon(
              onPressed: canSave ? save : null,
              icon: const Icon(Icons.save_outlined),
              label: Text(l10n.save),
            ),
        ],
        child: ListView(
          controller: scrollCtrl,
          children: [
            if (settings.showImages) ...[
              switch (true) {
                _ when (_lookingUpBarcode || hasEditableImage) => desktop
                    ? Align(
                        alignment: Alignment.centerLeft,
                        child: SizedBox(width: 380, child: imagePreview()),
                      )
                    : imagePreview(),
                _ => Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.image),
                        label: Text(l10n.setImage),
                        onPressed: setImage,
                      ),
                      if (supportsCameraCapture)
                        TextButton.icon(
                          icon: const Icon(Icons.camera_alt),
                          label: Text(l10n.takePhoto),
                          onPressed: () => setImage(source: ImageSource.camera),
                        ),
                    ],
                  )
              },
              const SizedBox(height: 8),
            ] else if (_lookingUpBarcode) ...[
              const SizedBox(
                height: 96,
                child: ClipRRect(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                  child: _FoodImageLoading(),
                ),
              ),
              const SizedBox(height: 8),
            ],
            TextField(
              key: const Key('name_field'),
              controller: nameController,
              enabled: !_lookingUpBarcode,
              autofocus: !_lookingUpBarcode && widget.id == null,
              decoration: InputDecoration(
                floatingLabelBehavior: FloatingLabelBehavior.always,
                labelText: l10n.name,
                hintText: switch (true) {
                  _ when _lookingUpBarcode => '…',
                  _ => showList ? l10n.searchFoodsAndMeals : null
                },
                suffixIcon: switch (true) {
                  _ when _lookingUpBarcode => null,
                  _ => switch (true) {
                      _
                          when (selectedFood != null ||
                              _selectedMealId != null ||
                              _creatingFood) =>
                        IconButton(
                          tooltip: l10n.clearSelection,
                          icon: const Icon(Icons.close),
                          onPressed: _clearSelection,
                        ),
                      _ => supportsBarcodeCamera
                          ? IconButton(
                              icon: const Icon(Icons.barcode_reader),
                              onPressed: _scanFood,
                            )
                          : null
                    }
                },
              ),
              textCapitalization: TextCapitalization.sentences,
              onChanged: (value) {
                if (_creatingFood || selectedFood != null) {
                  setState(() {
                    foodDirty = true;
                  });
                } else {
                  _performSearch(value);
                }
              },
            ),
            const SizedBox(height: 8),
            if (showList) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _startCreatingFood,
                  icon: const Icon(Icons.add),
                  label: Text(l10n.addFood),
                ),
              ),
              for (final result in searchResults)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: _buildResultLeading(result),
                  title: Text(
                    result.type == _ResultType.openFoodFacts
                        ? l10n.searchOpenFoodFactsFor(result.name)
                        : result.name,
                  ),
                  subtitle: switch (true) {
                    _ when result.type == _ResultType.meal => Text(l10n.meal),
                    _ => result.food?.calories != null
                        ? Text(
                            '${formatter.format(result.food!.calories!)} kcal',
                          )
                        : null
                  },
                  onTap: () => _onResultTap(result),
                ),
            ] else ...[
              TextField(
                controller: quantity,
                enabled: !_lookingUpBarcode,
                focusNode: quantityNode,
                decoration: InputDecoration(
                  label: Text(l10n.quantity),
                  suffixText: switch (true) {
                    _ when _lookingUpBarcode => null,
                    _ => _selectedMealId != null
                        ? '${formatter.format(_mealCalsPerServing * _num(quantity))} kcal'
                        : '${formatter.format(entryCalories)} kcal'
                  },
                ),
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                onTap: () => quantity.selection = TextSelection(
                  baseOffset: 0,
                  extentOffset: quantity.text.length,
                ),
                textInputAction: TextInputAction.next,
                onChanged: (value) => setState(() {}),
                onSubmitted: (value) {
                  if (selectedFood != null) save();
                },
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: unit,
                decoration: InputDecoration(labelText: l10n.unit),
                items: unitOptions.map((String value) {
                  if (value == 'serving' &&
                      (selectedFood != null || _scannedFoodDraft != null)) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(
                        l10n.servingWithAmountUnit(
                          formatter.format(servingSize),
                          shortUnit,
                        ),
                      ),
                    );
                  }
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(localizedUnit(l10n, value)),
                  );
                }).toList(),
                onChanged: _lookingUpBarcode
                    ? null
                    : (String? newValue) {
                        setState(() {
                          unit = newValue!;
                        });
                      },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.createdDate),
                subtitle: Text(
                  formatDisplayDate(
                    context,
                    created ?? DateTime.now(),
                    settings.longDateFormat,
                  ),
                ),
                trailing:
                    desktop ? const Icon(Icons.edit_calendar_outlined) : null,
                onTap: () => pickDate(),
              ),
              if (_selectedMealId == null && !kIsWeb)
                TextField(
                  controller: barcode,
                  enabled: !_lookingUpBarcode,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() => foodDirty = true),
                  decoration: InputDecoration(
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    labelText: l10n.barcode,
                    suffixIcon: _lookingUpBarcode
                        ? null
                        : ScanBarcode(
                            text: true,
                            value: barcode.text,
                            barcodeOnly: selectedFood != null || _creatingFood,
                            onBarcode: (value) {
                              barcode.text = value;
                              setState(() => foodDirty = true);
                            },
                            onDraft: _applyFoodDraft,
                            onFood: (food) {
                              // Only resolve a scanned food when selecting a food,
                              // never when editing an existing/manual food's barcode.
                              barcode.text = food.barcode ?? '';
                              _applyFood(food);
                            },
                          ),
                  ),
                ),
              if (_selectedMealId == null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: calories,
                        enabled: !_lookingUpBarcode,
                        focusNode: caloriesNode,
                        decoration: nutritionDecoration(l10n.calories),
                        onTap: () => selectAll(calories),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (value) {
                          setState(() {
                            foodDirty = true;
                            kilojoules.text = formatter.format(
                              formatter.parse(value) * 4.184,
                            );
                          });
                        },
                        onSubmitted: (value) => selectAll(kilojoules),
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                    if (unit != 'kilojoules') ...[
                      const SizedBox(width: 16.0),
                      Expanded(
                        child: TextField(
                          controller: kilojoules,
                          enabled: !_lookingUpBarcode,
                          decoration: nutritionDecoration(l10n.kilojoules),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (value) {
                            setState(() {
                              foodDirty = true;
                              calories.text = formatter.format(
                                formatter.parse(value) / 4.184,
                              );
                            });
                          },
                          onSubmitted: (value) => selectAll(protein),
                          onTap: () => selectAll(kilojoules),
                          textInputAction: TextInputAction.next,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: protein,
                        enabled: !_lookingUpBarcode,
                        decoration: nutritionDecoration(l10n.protein),
                        onTap: () => selectAll(protein),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (value) {
                          setState(() {
                            foodDirty = true;
                          });
                        },
                        onSubmitted: (value) => selectAll(carb),
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: carb,
                        enabled: !_lookingUpBarcode,
                        decoration: nutritionDecoration(l10n.carbs),
                        onTap: () => selectAll(carb),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (value) {
                          setState(() {
                            foodDirty = true;
                          });
                        },
                        textInputAction: TextInputAction.next,
                        onSubmitted: (value) => selectAll(fat),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: fat,
                        enabled: !_lookingUpBarcode,
                        decoration: nutritionDecoration(l10n.fat),
                        onTap: () => selectAll(fat),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (value) {
                          setState(() {
                            foodDirty = true;
                          });
                        },
                        onSubmitted: (value) => selectAll(fiber),
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: fiber,
                        enabled: !_lookingUpBarcode,
                        decoration: nutritionDecoration(l10n.fiber),
                        onTap: () => selectAll(fiber),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (value) {
                          setState(() {
                            foodDirty = true;
                          });
                        },
                        onSubmitted: (value) => save(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: totalCell(
                        label: l10n.nutritionPerQuantityUnit(
                          l10n.calories,
                          quantity.text,
                          shortUnit,
                        ),
                        value: '${formatter.format(entryCalories)} kcal',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: totalCell(
                        label: l10n.kilojoules,
                        value: '${formatter.format(entryKJ)} kJ',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: totalCell(
                        label: l10n.protein,
                        value: '${formatter.format(entryProtein)} g',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: totalCell(
                        label: l10n.carbs,
                        value: '${formatter.format(entryCarb)} g',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: totalCell(
                        label: l10n.fat,
                        value: '${formatter.format(entryFat)} g',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: totalCell(
                        label: l10n.fiber,
                        value: '${formatter.format(entryFiber)} g',
                      ),
                    ),
                  ],
                ),
              ], // end if (_selectedMealId == null)
              if (_selectedMealId != null) ...[
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: totalCell(
                        label: l10n.nutritionPerQuantityUnit(
                          l10n.calories,
                          quantity.text,
                          l10n.unitServing,
                        ),
                        value:
                            '${formatter.format(_mealCalsPerServing * _num(quantity))} kcal',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: totalCell(
                        label: l10n.kilojoules,
                        value:
                            '${formatter.format(_mealCalsPerServing * _num(quantity) * 4.184)} kJ',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: totalCell(
                        label: l10n.protein,
                        value:
                            '${formatter.format(_mealProteinPerServing * _num(quantity))} g',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: totalCell(
                        label: l10n.carbs,
                        value:
                            '${formatter.format(_mealCarbPerServing * _num(quantity))} g',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: totalCell(
                        label: l10n.fat,
                        value:
                            '${formatter.format(_mealFatPerServing * _num(quantity))} g',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: totalCell(
                        label: l10n.fiber,
                        value:
                            '${formatter.format(_mealFiberPerServing * _num(quantity))} g',
                      ),
                    ),
                  ],
                ),
              ],
            ],
            if (!showList &&
                _selectedMealId == null &&
                (_creatingFood || selectedFood != null))
              Center(
                child: TextButton.icon(
                  icon: const Icon(Icons.cloud_upload_outlined),
                  label: Text(l10n.offSubmitFood),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => OffSubmissionPage(
                        frontImage: imageFile,
                        name: nameController.text,
                        barcode: barcode.text,
                        servingSize: _foodServingSize,
                        servingUnit: _foodServingUnit,
                        nutrients: {
                          Nutrient.energyKCal:
                              formatter.tryParse(calories.text)?.toDouble(),
                          Nutrient.proteins:
                              formatter.tryParse(protein.text)?.toDouble(),
                          Nutrient.fat:
                              formatter.tryParse(fat.text)?.toDouble(),
                          Nutrient.carbohydrates:
                              formatter.tryParse(carb.text)?.toDouble(),
                          Nutrient.fiber:
                              formatter.tryParse(fiber.text)?.toDouble(),
                        },
                      ),
                    ),
                  ),
                ),
              ),
            if (widget.id != null &&
                !showList &&
                (selectedFood != null || _selectedMealId != null)) ...[
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.center,
                child: StreamBuilder<RepeatEntry?>(
                  stream: _repeatStream,
                  builder: (context, snapshot) {
                    final rule = snapshot.data;
                    return TextButton.icon(
                      icon: const Icon(Icons.repeat),
                      label: Text(
                        rule == null
                            ? l10n.repeatEntry
                            : l10n.repeatingEntryFrequency(
                                repeatFrequency(l10n, rule.weekdayMask),
                              ),
                      ),
                      onPressed: (snapshot.hasError ||
                              snapshot.connectionState ==
                                  ConnectionState.waiting)
                          ? null
                          : () => _openRepeatConfiguration(rule),
                    );
                  },
                ),
              ),
            ],
            if (!desktop)
              SizedBox(height: navigationBottomClearance(context) + 64),
          ],
        ),
      ),
      floatingActionButton: switch (true) {
        _ when !showSave || desktop => null,
        _ => Padding(
            padding: EdgeInsets.only(
              bottom: hasBottomNav ? BottomNav.totalOverlayHeight : 0,
            ),
            child: AnimatedFab(
              onTap: canSave ? save : null,
              label: l10n.save,
              icon: Icons.save,
              scroll: scrollCtrl,
            ),
          )
      },
    );
  }
}

class _FoodImageLoading extends StatefulWidget {
  const _FoodImageLoading();

  @override
  State<_FoodImageLoading> createState() => _FoodImageLoadingState();
}

class _FoodImageLoadingState extends State<_FoodImageLoading>
    with SingleTickerProviderStateMixin {
  late final _steam = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _steam.stop();
      _steam.value = 0.5;
    } else if (!_steam.isAnimating) {
      _steam.repeat();
    }
  }

  @override
  void dispose() {
    _steam.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.surfaceContainer,
      child: Center(
        child: SizedBox(
          width: 80,
          height: 80,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Icon(Icons.ramen_dining_rounded, size: 58, color: colors.primary),
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _steam,
                  builder: (context, child) => Stack(
                    children: [
                      for (var trail = 0; trail < 3; trail++)
                        _steamTrail(trail, colors.primary),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _steamTrail(int trail, Color color) {
    final phase = (_steam.value + trail / 3) % 1;
    return Positioned(
      left: 26.0 + trail * 12,
      bottom: 47.0 + phase * 18,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 2.4 * phase * (1 - phase)),
          borderRadius: BorderRadius.circular(2),
        ),
        child: const SizedBox(width: 3, height: 9),
      ),
    );
  }
}
