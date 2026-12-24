import 'package:cached_network_image/cached_network_image.dart';
import 'package:drift/drift.dart';
import 'package:fit_book/bottom_nav.dart';
import 'package:fit_book/empty_state.dart';
import 'package:fit_book/main.dart';
import 'package:fit_book/logging.dart';
import 'package:fit_book/l10n/l10n.dart';
import 'package:fit_book/scan_barcode.dart';
import 'package:fit_book/off_search_client.dart';
import 'package:fit_book/settings/settings_state.dart';
import 'package:fit_book/utils.dart';
import 'package:material_ui/material_ui.dart' as material;
import 'package:material_ui/material_ui.dart';
import 'package:openfoodfacts/openfoodfacts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class SearchOpenFoodFacts extends StatefulWidget {
  const SearchOpenFoodFacts({
    super.key,
    this.terms,
    this.client = const OffSearchClient(),
    this.scanBarcode = performBarcodeScan,
  });
  final OffSearchClient client;
  final Future<BarcodeScanResult> Function(BuildContext) scanBarcode;
  final String? terms;

  @override
  State<SearchOpenFoodFacts> createState() => _SearchOpenFoodFactsState();
}

class _SearchOpenFoodFactsState extends State<SearchOpenFoodFacts> {
  final searchCtrl = TextEditingController();

  List<Product> products = [];
  bool searching = false;
  bool hasSearched = false;
  bool cards = true;
  bool selecting = false;
  bool failed = false;
  int searchGeneration = 0;
  Map<String, Product> nutritionPreviews = {};

  @override
  void initState() {
    super.initState();
    if (widget.terms?.isNotEmpty == true) {
      searchCtrl.text = widget.terms!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) search(searchCtrl.text);
      });
    }
  }

  Future<void> search(String term) async {
    final generation = ++searchGeneration;
    final trimmed = term.trim();
    if (trimmed.isEmpty) {
      setState(() {
        products = [];
        nutritionPreviews = {};
        searching = false;
        hasSearched = false;
        failed = false;
      });
      return;
    }
    setState(() {
      searching = true;
      hasSearched = true;
      failed = false;
      nutritionPreviews = {};
    });
    talker.info('Searching Open Food Facts');

    try {
      final results = await widget.client
          .search(trimmed, Localizations.localeOf(context).languageCode);
      if (!mounted || generation != searchGeneration) return;
      setState(() {
        products = results;
        searching = false;
      });
      final foodUnit = context.read<SettingsState>().value.foodUnit;
      final perSize =
          foodUnit == 'serving' ? PerSize.serving : PerSize.oneHundredGrams;
      final missing = results
          .where(
            (product) => product.nutriments?.getComputedKJ(perSize) == null,
          )
          .map((product) => product.barcode!)
          .toList();
      if (missing.isNotEmpty) {
        try {
          final previews = await widget.client.previews(missing);
          if (mounted && generation == searchGeneration) {
            setState(() => nutritionPreviews = previews);
          }
        } catch (error, stackTrace) {
          talker.handle(
            error,
            stackTrace,
            'Open Food Facts nutrition previews failed',
          );
        }
      }
      talker.info(
        'Open Food Facts search completed with ${products.length} results',
      );
    } catch (error, stackTrace) {
      talker.handle(error, stackTrace, 'Open Food Facts search failed');
      if (mounted && generation == searchGeneration) {
        setState(() {
          products = [];
          failed = true;
        });
      }
    } finally {
      if (mounted && generation == searchGeneration)
        setState(() {
          searching = false;
        });
    }
  }

  @override
  void dispose() {
    searchCtrl.dispose();
    super.dispose();
  }

  String? calorieLabel(Product product, BuildContext context) {
    final foodUnit = context.read<SettingsState>().value.foodUnit;
    final perSize =
        foodUnit == 'serving' ? PerSize.serving : PerSize.oneHundredGrams;
    final kj = product.nutriments?.getComputedKJ(perSize) ??
        nutritionPreviews[product.barcode]?.nutriments?.getComputedKJ(perSize);
    if (kj == null || !kj.isFinite || kj < 0) return null;
    final formatter = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    )
      ..minimumFractionDigits = 2
      ..maximumFractionDigits = 2;
    return context.l10n.kcalValue(formatter.format(kj / 4.184));
  }

  Widget productsBuilder(BuildContext context) {
    if (searching || selecting)
      return const Expanded(child: Center(child: CircularProgressIndicator()));
    if (products.isEmpty == true)
      return Expanded(
        child: AppEmptyState(
          icon: hasSearched
              ? Icons.search_off_rounded
              : Icons.manage_search_rounded,
          title: switch (true) {
            _ when failed => context.l10n.loadDataFailed,
            _ => hasSearched
                ? context.l10n.noMatchingProducts
                : context.l10n.searchOpenFoodFacts
          },
          message: hasSearched
              ? context.l10n.tryAnotherNameOrScanBarcode
              : context.l10n.enterFoodNameToSearch,
        ),
      );

    if (cards)
      return Expanded(
        child: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: navigationBottomClearance(context)),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 8.0,
            runSpacing: 8.0,
            children: products.map((product) {
              return factCard(product, context);
            }).toList(),
          ),
        ),
      );
    return Expanded(
      child: ListView.builder(
        padding: EdgeInsets.only(bottom: navigationBottomClearance(context)),
        itemCount: products.length,
        itemBuilder: (context, index) {
          final product = products[index];
          return factTile(product, context);
        },
      ),
    );
  }

  Future<void> scan() async {
    if (selecting) return;
    setState(() => selecting = true);
    try {
      final result = await widget.scanBarcode(context);
      if (!mounted) return;
      if (result.food != null ||
          result.draft != null ||
          result.barcode != null) {
        Navigator.of(context).pop(result);
      }
    } catch (error, stackTrace) {
      talker.handle(error, stackTrace, 'Open Food Facts barcode scan failed');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.loadDataFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => selecting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.searchOpenFoodFacts)),
      body: material.Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: SearchBar(
              hintText: context.l10n.submitToSearch,
              enabled: !selecting,
              onSubmitted: (value) => search(value),
              onChanged: (value) => setState(() {}),
              padding: WidgetStateProperty.all(
                const EdgeInsets.only(right: 8.0),
              ),
              controller: searchCtrl,
              textCapitalization: TextCapitalization.sentences,
              leading: switch (true) {
                _ when searchCtrl.text.isEmpty == true => const Padding(
                    padding: EdgeInsets.only(left: 16.0, right: 8.0),
                    child: Icon(Icons.search),
                  ),
                _ => IconButton(
                    onPressed: selecting
                        ? null
                        : () {
                            searchCtrl.text = '';
                            search('');
                          },
                    icon: const Icon(Icons.clear),
                    tooltip: context.l10n.clear,
                    padding: const EdgeInsets.only(left: 16.0, right: 8.0),
                  )
              },
              trailing: [
                cards
                    ? IconButton(
                        icon: const Icon(Icons.list),
                        onPressed: () {
                          setState(() {
                            cards = false;
                          });
                        },
                      )
                    : IconButton(
                        icon: const Icon(Icons.crop_portrait),
                        onPressed: () {
                          setState(() {
                            cards = true;
                          });
                        },
                      ),
              ],
            ),
          ),
          Builder(builder: (context) => productsBuilder(context)),
        ],
      ),
      floatingActionButton: switch (true) {
        _ when supportsBarcodeCamera => Padding(
            padding: EdgeInsets.only(
              bottom: navigationBottomClearance(context),
            ),
            child: FloatingActionButton.extended(
              label: Text(context.l10n.scanBarcode),
              onPressed: selecting ? null : scan,
              icon: const Icon(Icons.barcode_reader),
            ),
          ),
        _ => null
      },
    );
  }

  Future<void> tap(Product product) async {
    if (selecting || product.barcode == null) return;
    setState(() => selecting = true);
    try {
      final full = await widget.client.details(product.barcode!);
      if (!mounted) return;
      full.productName = product.productName ?? full.productName;
      final settings = context.read<SettingsState>().value;
      final companion = mapOpenFoodFacts(full, settings.foodUnit).copyWith(
        favorite: Value(settings.favoriteNew),
        barcode: Value(product.barcode),
        created: Value(DateTime.now()),
      );
      final id = await db.foods.insertOne(companion);
      final food =
          await (db.foods.select()..where((u) => u.id.equals(id))).getSingle();
      if (mounted) Navigator.of(context).pop(BarcodeScanResult.food(food));
    } catch (error, stackTrace) {
      talker.handle(error, stackTrace, 'Open Food Facts product lookup failed');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.loadDataFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => selecting = false);
    }
  }

  Widget factCard(Product product, BuildContext context) {
    final calories = calorieLabel(product, context);
    String brand = product.brands?.split(',').first ?? '';
    String title =
        product.productName != null ? "${product.productName} - " : '';

    return GestureDetector(
      onTap: () => tap(product),
      child: Card(
        child: material.SizedBox(
          width: 165,
          child: material.Column(
            children: [
              if (product.imageFrontUrl?.isNotEmpty == true)
                CachedNetworkImage(
                  imageUrl: product.imageFrontUrl!,
                  memCacheWidth:
                      (165 * MediaQuery.devicePixelRatioOf(context)).round(),
                  placeholder: (context, url) => const SizedBox(
                    height: 80,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
              material.Padding(
                padding: const EdgeInsets.all(8.0),
                child: material.Column(
                  children: [
                    Text('$title$brand ${product.quantity ?? ''}'),
                    if (calories != null) Text(calories),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  ListTile factTile(
    Product product,
    material.BuildContext context,
  ) {
    final calories = calorieLabel(product, context);
    return ListTile(
      title: Text(product.productName ?? ""),
      subtitle: Text(
        [product.brands, product.quantity, calories]
            .whereType<String>()
            .join(' · '),
      ),
      trailing: product.imageFrontSmallUrl?.isNotEmpty == true
          ? CachedNetworkImage(
              imageUrl: product.imageFrontSmallUrl!,
              memCacheWidth:
                  (96 * MediaQuery.devicePixelRatioOf(context)).round(),
              placeholder: (context, url) => const SizedBox(
                height: 100,
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          : null,
      onTap: () => tap(product),
    );
  }
}
