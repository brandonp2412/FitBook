import 'package:file_picker/file_picker.dart';
import 'package:fit_book/image_capture.dart';
import 'package:fit_book/web_camera_dialog.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:fit_book/l10n/l10n.dart';
import 'package:fit_book/settings/open_food_facts_login.dart';
import 'package:fit_book/settings/settings_state.dart';
import 'package:fit_book/utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfoodfacts/openfoodfacts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

typedef OffProductWriter = Future<Status> Function(User user, Product product);
typedef OffProductReader = Future<ProductResultV3> Function(String barcode);

typedef OffImageWriter = Future<Status> Function(User user, SendImage image);
typedef OffPhotoPicker = Future<Uint8List?> Function(bool camera);

/// Match the SDK's authenticated image upload contract, but use a fixed
/// filename instead of the potentially enormous embedded data URI filename.
Future<http.MultipartRequest> buildOffImageRequest(
  User user,
  SendImage image,
) async {
  final bytes = image.imageUri.data?.contentAsBytes() ??
      await XFile(image.imageUri.toFilePath()).readAsBytes();
  final extension = offImageExtension(bytes);
  final request = http.MultipartRequest(
    'POST',
    uriHelperFoodProd.getUri(
      path: '/cgi/product_image_upload.pl',
      addUserAgentParameters: false,
    ),
  );
  final agent = OpenFoodAPIConfiguration.userAgent;
  if (agent == null) throw StateError('Missing OFF user agent');
  if (!kIsWeb) request.headers['User-Agent'] = agent.toValueString();
  request.headers['Accept'] = 'application/json';
  request.fields.addAll(
    HttpHelper.addUserAgentParameters({
      ...user.toData(),
      ...image.toData(),
    }).cast<String, String>(),
  );
  request.files.add(
    http.MultipartFile.fromBytes(
      image.getImageDataKey(),
      bytes,
      filename: 'product.$extension',
      contentType:
          http.MediaType('image', extension == 'jpg' ? 'jpeg' : extension),
    ),
  );
  return request;
}

Future<Status> uploadOffImage(User user, SendImage image) async {
  final request = await buildOffImageRequest(user, image);
  final response = await http.Response.fromStream(await request.send());
  if (response.statusCode != 200) return Status(status: response.statusCode);
  return Status.fromApiResponse(response.body);
}

String offImageExtension(Uint8List bytes) {
  if (bytes.length >= 3 &&
      bytes[0] == 255 &&
      bytes[1] == 216 &&
      bytes[2] == 255) return 'jpg';
  if (bytes.length >= 8 &&
      bytes[0] == 137 &&
      bytes[1] == 80 &&
      bytes[2] == 78 &&
      bytes[3] == 71) return 'png';
  if (bytes.length >= 12 &&
      String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
      String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') return 'webp';
  throw const FormatException('Unsupported image');
}

Uri offImageUri(String path) =>
    isEmbeddedImage(path) ? Uri.parse(path) : Uri.file(path);

class _ContributionProduct extends Product {
  _ContributionProduct({
    required super.barcode,
    required super.productName,
    super.brands,
    super.quantity,
    super.ingredientsText,
    super.nutrimentDataPer,
    super.nutriments,
  });
  @override
  Map<String, String> toServerData() => {
        ...super.toServerData(),
        'app_name': 'FitBook',
        for (final nutrient in Nutrient.values)
          if (nutriments?.getValue(nutrient, PerSize.oneHundredGrams) != null)
            'nutriment_${nutrient.offTag}_unit':
                nutrient == Nutrient.energyKCal ? 'kcal' : 'g',
      };
}

Future<ProductResultV3> _readOffProduct(String barcode) =>
    OpenFoodAPIClient.getProductV3(
      ProductQueryConfiguration(
        barcode,
        version: ProductQueryVersion.v3,
        fields: [ProductField.BARCODE, ProductField.NUTRIMENT_DATA_PER],
      ),
    );

bool validOffBarcode(String code) {
  if (!RegExp(r'^(?:[0-9]{8}|[0-9]{12}|[0-9]{13}|[0-9]{14})$').hasMatch(code) ||
      !RegExp(r'[1-9]').hasMatch(code)) return false;
  var sum = 0;
  for (var i = 0; i < code.length; i++) {
    sum += int.parse(code[i]) * ((code.length - i).isEven ? 3 : 1);
  }
  return sum % 10 == 0;
}

double? offNutritionFactor(double? size, String? unit) {
  if (size == null || !size.isFinite || size <= 0) return null;
  final amount = switch (unit) {
    'grams' || 'milliliters' => size,
    'kilograms' || 'liters' => size * 1000,
    'milligrams' => size / 1000,
    'ounces' => size * 28.349523125,
    'pounds' => size * 453.59237,
    _ => null,
  };
  return amount == null ? null : 100 / amount;
}

Product buildOffProduct({
  required String barcode,
  required String name,
  required Map<Nutrient, double> nutrients,
  String? brand,
  String? quantity,
  String? ingredients,
}) {
  if (!validOffBarcode(barcode)) throw ArgumentError('Invalid barcode');
  if (name.trim().isEmpty) throw ArgumentError('Missing product name');
  final nutriments = Nutriments.empty();
  for (final entry in nutrients.entries) {
    if (!entry.value.isFinite || entry.value < 0)
      throw ArgumentError('Invalid nutrition value');
    nutriments.setValue(entry.key, PerSize.oneHundredGrams, entry.value);
  }
  String? optional(String? value) =>
      value == null || value.trim().isEmpty ? null : value.trim();
  return _ContributionProduct(
    barcode: barcode,
    productName: name.trim(),
    brands: optional(brand),
    quantity: optional(quantity),
    ingredientsText: optional(ingredients),
    nutrimentDataPer: nutrients.isEmpty ? null : '100g',
    nutriments: nutrients.isEmpty ? null : nutriments,
  );
}

class OffSubmissionPage extends StatefulWidget {
  const OffSubmissionPage({
    super.key,
    required this.name,
    required this.barcode,
    required this.servingSize,
    required this.servingUnit,
    required this.nutrients,
    this.writer,
    this.reader,
    this.frontImage,
    this.imageWriter,
    this.photoPicker,
  });
  final String name;
  final String barcode;
  final double? servingSize;
  final String? servingUnit;
  final Map<Nutrient, double?> nutrients;
  final OffProductWriter? writer;
  final OffProductReader? reader;
  final String? frontImage;
  final OffImageWriter? imageWriter;
  final OffPhotoPicker? photoPicker;
  @override
  State<OffSubmissionPage> createState() => _OffSubmissionPageState();
}

class _OffSubmissionPageState extends State<OffSubmissionPage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.name);
  late final _barcode = TextEditingController(text: widget.barcode);
  final _brand = TextEditingController();
  final _quantity = TextEditingController();
  final _ingredients = TextEditingController();
  late final _factor =
      offNutritionFactor(widget.servingSize, widget.servingUnit);
  final _nutrition = <Nutrient, TextEditingController>{};
  bool _initialized = false;
  bool _reviewed = false;
  bool _submitting = false;
  bool _productSaved = false;
  final _uploaded = <ImageField>{};
  late final Map<ImageField, String> _photos = {
    if (widget.frontImage?.isNotEmpty == true)
      ImageField.FRONT: widget.frontImage!,
  };
  static const _photoFields = [
    ImageField.FRONT,
    ImageField.NUTRITION,
    ImageField.INGREDIENTS,
    ImageField.PACKAGING,
  ];

  String _photoLabel(ImageField field, AppLocalizations l10n) =>
      switch (field) {
        ImageField.FRONT => l10n.offPhotoFront,
        ImageField.NUTRITION => l10n.offPhotoNutrition,
        ImageField.INGREDIENTS => l10n.offPhotoIngredients,
        _ => l10n.offPhotoPackaging,
      };

  Future<void> _pickPhoto(ImageField field, bool camera) async {
    try {
      final Uint8List? bytes;
      if (widget.photoPicker != null) {
        bytes = await widget.photoPicker!(camera);
      } else if (camera && kIsWeb) {
        bytes = await showDialog<Uint8List>(
          context: context,
          builder: (_) => const WebCameraDialog(),
        );
      } else if (camera) {
        bytes =
            await (await ImagePicker().pickImage(source: ImageSource.camera))
                ?.readAsBytes();
      } else {
        bytes = await (await FilePicker.pickFile(type: FileType.image))
            ?.xFile
            .readAsBytes();
      }
      if (bytes == null || !mounted) return;
      final extension = offImageExtension(bytes);
      setState(() {
        _photos[field] = Uri.dataFromBytes(
          bytes!,
          mimeType: 'image/${extension == 'jpg' ? 'jpeg' : extension}',
        ).toString();
        _uploaded.remove(field);
        _reviewed = false;
      });
    } catch (_) {
      if (mounted) toast(context, context.l10n.imageError);
    }
  }

  Widget _photoRow(ImageField field) {
    final l10n = context.l10n;
    final photo = _photos[field];
    final uploaded = _uploaded.contains(field);
    return ListTile(
      key: ValueKey(field),
      contentPadding: EdgeInsets.zero,
      leading: SizedBox(
        width: 48,
        height: 48,
        child: photo == null
            ? const Icon(Icons.image_outlined)
            : ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: storedImage(
                  photo,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const Icon(Icons.broken_image_outlined),
                ),
              ),
      ),
      title: Text(_photoLabel(field, l10n)),
      trailing: switch (true) {
        _ when uploaded => const Icon(Icons.check_circle_outline),
        _ => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: l10n.setImage,
                icon: const Icon(Icons.photo_library_outlined),
                onPressed: _submitting ? null : () => _pickPhoto(field, false),
              ),
              if (supportsCameraCapture)
                IconButton(
                  tooltip: l10n.takePhoto,
                  icon: const Icon(Icons.camera_alt_outlined),
                  onPressed: _submitting ? null : () => _pickPhoto(field, true),
                ),
              if (photo != null)
                IconButton(
                  tooltip: l10n.deleteImage,
                  icon: const Icon(Icons.close),
                  onPressed: _submitting
                      ? null
                      : () => setState(() {
                            _photos.remove(field);
                            _reviewed = false;
                          }),
                ),
            ],
          ),
      },
    );
  }

  NumberFormat get _format => NumberFormat.decimalPattern(
        Localizations.localeOf(context).toLanguageTag(),
      )..maximumFractionDigits = 6;

  static const _fields = [
    Nutrient.energyKCal,
    Nutrient.proteins,
    Nutrient.fat,
    Nutrient.saturatedFat,
    Nutrient.carbohydrates,
    Nutrient.sugars,
    Nutrient.fiber,
    Nutrient.sodium,
  ];
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    for (final nutrient in _fields) {
      final value = widget.nutrients[nutrient];
      // FitBook initializes unknown nutrients to zero; don't publish those.
      final factor = _factor;
      final multiplier = nutrient == Nutrient.sodium ? 1000 : 1;
      _nutrition[nutrient] = TextEditingController(
        text: factor != null && value != null && value.isFinite && value > 0
            ? _format.format(value * factor * multiplier)
            : '',
      );
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _barcode,
      _brand,
      _quantity,
      _ingredients,
      ..._nutrition.values,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_reviewed || !_form.currentState!.validate()) return;
    final settings = context.read<SettingsState>().value;
    final login = settings.offLogin?.trim() ?? '';
    final password = settings.offPassword ?? '';
    if (login.isEmpty || password.isEmpty) return;
    final values = <Nutrient, double>{};
    for (final entry in _nutrition.entries) {
      if (entry.value.text.trim().isEmpty) continue;
      final value = _format.parse(entry.value.text.trim()).toDouble();
      values[entry.key] = entry.key == Nutrient.sodium ? value / 1000 : value;
    }
    final product = buildOffProduct(
      barcode: _barcode.text.trim(),
      name: _name.text,
      nutrients: values,
      brand: _brand.text,
      quantity: _quantity.text,
      ingredients: _ingredients.text,
    );
    setState(() => _submitting = true);
    try {
      final user = User(userId: login, password: password);
      if (!_productSaved) {
        final existing =
            await (widget.reader ?? _readOffProduct)(product.barcode!)
                .timeout(const Duration(seconds: 15));
        if (!mounted) return;
        if (existing.product == null &&
            existing.result?.id != ProductResultV3.resultProductNotFound) {
          toast(context, context.l10n.offSubmitFailed);
          return;
        }
        if (values.isNotEmpty &&
            existing.product != null &&
            existing.product!.nutrimentDataPer != '100g') {
          toast(context, context.l10n.offSubmitBasisConflict);
          return;
        }
        final status = await (widget.writer ?? OpenFoodAPIClient.saveProduct)(
          user,
          product,
        ).timeout(const Duration(seconds: 45));
        if (!mounted) return;
        if (status.status != 1 && status.status != '1') {
          toast(context, context.l10n.offSubmitFailed);
          return;
        }
        setState(() => _productSaved = true);
      }
      final languageCode = Localizations.localeOf(context).languageCode;
      final language = OpenFoodFactsLanguage.values.firstWhere(
        (language) => language.offTag == languageCode,
        orElse: () => OpenFoodFactsLanguage.ENGLISH,
      );
      for (final entry in _photos.entries) {
        if (_uploaded.contains(entry.key)) continue;
        try {
          final result = await (widget.imageWriter ?? uploadOffImage)(
            user,
            SendImage(
              barcode: product.barcode!,
              imageField: entry.key,
              lang: language,
              imageUri: offImageUri(entry.value),
            ),
          ).timeout(const Duration(seconds: 90));
          if (!mounted) return;
          if (result.status == 1 || result.status == '1') {
            setState(() => _uploaded.add(entry.key));
          }
        } catch (_) {
          if (!mounted) return;
        }
      }
      if (!mounted) return;
      if (_photos.keys.any((field) => !_uploaded.contains(field))) {
        toast(context, context.l10n.offPhotosPartial);
        return;
      }
      toast(context, context.l10n.offSubmitConfirmed);
      Navigator.pop(context, true);
    } catch (_) {
      if (mounted)
        toast(
          context,
          _productSaved
              ? context.l10n.offPhotosPartial
              : context.l10n.offSubmitFailed,
        );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _label(Nutrient nutrient, AppLocalizations l10n) => switch (nutrient) {
        Nutrient.energyKCal => '${l10n.calories} (kcal)',
        Nutrient.proteins => '${l10n.protein} (g)',
        Nutrient.fat => '${l10n.fat} (g)',
        Nutrient.carbohydrates => '${l10n.carbs} (g)',
        Nutrient.fiber => '${l10n.fiber} (g)',
        _ => '${localizedFoodFieldLabel(
            l10n,
            switch (nutrient) {
              Nutrient.saturatedFat => 'saturated_fats_g',
              Nutrient.sugars => 'sugars_g',
              _ => 'sodium_mg',
            },
          )} (${nutrient == Nutrient.sodium ? 'mg' : 'g'})',
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = context.watch<SettingsState>().value;
    final loggedIn = settings.offLogin?.trim().isNotEmpty == true &&
        settings.offPassword?.isNotEmpty == true;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.offSubmitFood)),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!loggedIn) ...[
                Text(l10n.offSubmitLoginRequired),
                const OpenFoodFactsLogin(),
              ],
              TextFormField(
                controller: _name,
                enabled: !_submitting && !_productSaved,
                decoration: InputDecoration(labelText: l10n.name),
                validator: (v) => v == null || v.trim().isEmpty
                    ? l10n.offSubmitNameRequired
                    : null,
              ),
              TextFormField(
                controller: _barcode,
                enabled: !_submitting && !_productSaved,
                decoration: InputDecoration(labelText: l10n.barcode),
                keyboardType: TextInputType.number,
                validator: (v) => validOffBarcode(v?.trim() ?? '')
                    ? null
                    : l10n.offSubmitBarcodeInvalid,
              ),
              TextFormField(
                controller: _brand,
                enabled: !_submitting && !_productSaved,
                decoration: InputDecoration(labelText: l10n.offSubmitBrand),
              ),
              TextFormField(
                controller: _quantity,
                enabled: !_submitting && !_productSaved,
                decoration: InputDecoration(labelText: l10n.offSubmitQuantity),
              ),
              TextFormField(
                controller: _ingredients,
                enabled: !_submitting && !_productSaved,
                decoration: InputDecoration(
                  labelText: l10n.offSubmitIngredients,
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 24),
              Text(
                l10n.offSubmitNutritionBasis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final entry in _nutrition.entries)
                TextFormField(
                  controller: entry.value,
                  enabled: !_submitting && !_productSaved,
                  decoration:
                      InputDecoration(labelText: _label(entry.key, l10n)),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return null;
                    final value = _format.tryParse(v.trim())?.toDouble();
                    return value == null || !value.isFinite || value < 0
                        ? l10n.offSubmitInvalidValue
                        : null;
                  },
                ),
              const SizedBox(height: 24),
              Text(
                l10n.offPhotos,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final field in _photoFields) _photoRow(field),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _reviewed,
                onChanged: _submitting
                    ? null
                    : (value) => setState(() => _reviewed = value ?? false),
                title: Text(l10n.offSubmitReview),
              ),
              FilledButton.icon(
                onPressed:
                    loggedIn && _reviewed && !_submitting ? _submit : null,
                icon: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.cloud_upload_outlined),
                label: Text(
                  _productSaved ? l10n.offRetryPhotos : l10n.offSubmitFood,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
