import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide Column;
import 'package:fit_book/l10n/l10n.dart';
import 'package:fit_book/main.dart';
import 'package:fit_book/logging.dart';
import 'package:fit_book/settings/settings_state.dart';
import 'package:fit_book/utils.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
import 'package:openfoodfacts/openfoodfacts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import 'database/database.dart';

bool get supportsBarcodeCamera =>
    !kIsWeb && (Platform.isAndroid || Platform.isIOS);

/// Treat a cleared barcode as absent rather than saving an empty identifier.
String? normalizeBarcode(String value) {
  final barcode = value.trim();
  return barcode.isEmpty ? null : barcode;
}

class BarcodeScanResult {
  final Food? food;
  final FoodsCompanion? draft;
  final String? barcode;

  const BarcodeScanResult.food(Food this.food)
      : barcode = null,
        draft = null;
  const BarcodeScanResult.draft(FoodsCompanion this.draft)
      : food = null,
        barcode = null;
  const BarcodeScanResult.barcode(String this.barcode)
      : food = null,
        draft = null;
  const BarcodeScanResult.cancelled()
      : food = null,
        barcode = null,
        draft = null;
}

Future<BarcodeScanResult> performBarcodeScan(
  BuildContext context, {
  bool barcodeOnly = false,
}) async {
  final barcode = await captureBarcode(context);
  if (barcode == null || !context.mounted) {
    return const BarcodeScanResult.cancelled();
  }
  return resolveScannedBarcode(context, barcode, barcodeOnly: barcodeOnly);
}

Future<String?> captureBarcode(BuildContext context) =>
    _openBarcodeScanner(context);

Future<void> scanBarcodeToPage(
  BuildContext context,
  Widget Function(String barcode) pageBuilder,
) async {
  await _openBarcodeScanner(context, pageBuilder: pageBuilder);
}

Future<String?> _openBarcodeScanner(
  BuildContext context, {
  Widget Function(String barcode)? pageBuilder,
}) async {
  if (!supportsBarcodeCamera) return null;

  final status = await Permission.camera.request();
  if (!status.isGranted) {
    talker.warning('Camera permission denied for barcode scan');
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.cameraPermissionRequired)),
      );
    }
    return null;
  }

  if (!context.mounted) return null;
  final barcode = await Navigator.of(context, rootNavigator: true).push<String>(
    PageRouteBuilder<String>(
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (_, __, ___) =>
          _BarcodeScannerPage(pageBuilder: pageBuilder),
    ),
  );
  if (barcode == null && pageBuilder == null) {
    talker.debug('Barcode scan cancelled');
  }
  return barcode;
}

/// Manually entered food barcode fields must not import or create products.
/// Other scanner entry points still look up local and online products.
Future<BarcodeScanResult> resolveScannedBarcode(
  BuildContext context,
  String barcode, {
  bool barcodeOnly = false,
}) async {
  if (barcodeOnly) return BarcodeScanResult.barcode(barcode);

  final food = await (db.foods.select()
        ..where((tbl) => tbl.barcode.equals(barcode))
        ..limit(1))
      .getSingleOrNull();
  if (food != null) {
    talker.debug('Found scanned food in local database');
    return BarcodeScanResult.food(food);
  }

  final cached = await (db.barcodeCache.select()
        ..where((entry) => entry.barcode.equals(barcode)))
      .getSingleOrNull();
  Product? product;
  if (cached != null) {
    try {
      product = Product.fromJson(
        jsonDecode(cached.productJson) as Map<String, dynamic>,
      );
    } catch (error, stackTrace) {
      talker.handle(error, stackTrace, 'Could not read cached barcode product');
    }
  }
  if (product == null) {
    try {
      final result = await OpenFoodAPIClient.getProductV3(
        ProductQueryConfiguration(
          barcode,
          version: ProductQueryVersion.v3,
        ),
      ).timeout(const Duration(seconds: 10));
      product = result.product;
    } catch (error, stackTrace) {
      talker.handle(error, stackTrace, 'Open Food Facts barcode lookup failed');
    }

    if (product != null) {
      try {
        await db.barcodeCache.insertOnConflictUpdate(
          BarcodeCacheCompanion.insert(
            barcode: barcode,
            productJson: jsonEncode(product.toJson()),
          ),
        );
      } catch (error, stackTrace) {
        talker.handle(error, stackTrace, 'Could not cache barcode product');
      }
    }
  }

  if (product == null) {
    talker.info('No product found for scanned barcode');
    return BarcodeScanResult.barcode(barcode);
  }

  if (!context.mounted) return const BarcodeScanResult.cancelled();
  final settings = context.read<SettingsState>().value;
  return BarcodeScanResult.draft(
    mapOpenFoodFacts(product, settings.foodUnit).copyWith(
      favorite: Value(settings.favoriteNew),
      barcode: Value(barcode),
    ),
  );
}

class _BarcodeScannerPage extends StatefulWidget {
  const _BarcodeScannerPage({this.pageBuilder});

  final Widget Function(String barcode)? pageBuilder;

  @override
  State<_BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends State<_BarcodeScannerPage> {
  static const _foodBarcodeFormats =
      Format.ean8 | Format.ean13 | Format.upca | Format.upce;

  bool _handled = false;
  bool _cameraFailed = false;
  final _cameraReady = Stopwatch();

  void _onScan(Code code) {
    final barcode = code.text?.trim();
    if (_handled ||
        barcode == null ||
        barcode.isEmpty ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _handled = true;
    final handoff = Stopwatch()..start();
    _cameraReady.stop();
    talker.info(
      'Scanned barcode ${_cameraReady.elapsedMilliseconds} ms after camera initialization',
    );
    final navigator = Navigator.of(context);
    final pageBuilder = widget.pageBuilder;
    if (pageBuilder == null) {
      navigator.pop(barcode);
    } else {
      navigator.pushReplacement<void, String>(
        PageRouteBuilder<void>(
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
          pageBuilder: (_, __, ___) => pageBuilder(barcode),
        ),
        result: barcode,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        handoff.stop();
        talker.info(
          'Diary editor first frame after ${handoff.elapsedMilliseconds} ms',
        );
      });
    }
    HapticFeedback.mediumImpact();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          ReaderWidget(
            codeFormat: _foodBarcodeFormats,
            cropPercent: 0.72,
            resolution: ResolutionPreset.medium,
            scanDelay: const Duration(milliseconds: 35),
            scanDelaySuccess: Duration.zero,
            showGallery: false,
            showToggleCamera: false,
            allowPinchZoom: true,
            actionButtonsAlignment: Alignment.bottomLeft,
            actionButtonsPadding: const EdgeInsets.all(20),
            actionButtonsBackgroundColor: Colors.black54,
            actionButtonsBackgroundBorderRadius: BorderRadius.circular(28),
            flashOnIcon: const Icon(Icons.flash_on_rounded),
            flashOffIcon: const Icon(Icons.flash_off_rounded),
            scannerOverlay: ScannerOverlayBorder(
              cutOutSize: 0.72,
              borderColor: colors.primary,
              borderWidth: 5,
              borderLength: 36,
              borderRadius: 20,
              overlayColor: Colors.black54,
            ),
            onControllerCreated: (_, error) {
              if (!mounted) return;
              if (error == null) {
                _cameraReady
                  ..reset()
                  ..start();
              } else {
                talker.handle(error, null, 'Unable to start barcode camera');
                setState(() => _cameraFailed = true);
              }
            },
            onScan: _onScan,
            onActionSecondButton: () => Navigator.of(context).pop(),
            actionSecondButtonIcon: const Icon(Icons.close_rounded),
          ),
          IgnorePointer(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 100),
                child: Column(
                  children: [
                    Text(
                      context.l10n.scanFoodBarcode,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        shadows: const [Shadow(blurRadius: 8)],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.l10n.holdBarcodeInFrame,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const Spacer(),
                    Text(
                      context.l10n.pinchToZoom,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_cameraFailed)
            ColoredBox(
              color: Colors.black87,
              child: SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.no_photography_outlined,
                          color: Colors.white,
                          size: 48,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          context.l10n.cameraStartFailed,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(context.l10n.close),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ScanBarcode extends StatefulWidget {
  final ValueChanged<Food> onFood;
  final ValueChanged<String> onBarcode;
  final ValueChanged<FoodsCompanion>? onDraft;
  final bool? text;
  final String? value;
  final bool barcodeOnly;

  const ScanBarcode({
    super.key,
    required this.onFood,
    required this.onBarcode,
    this.onDraft,
    this.text,
    this.value,
    this.barcodeOnly = false,
  });

  @override
  State<ScanBarcode> createState() => _ScanBarcodeState();
}

class _ScanBarcodeState extends State<ScanBarcode> {
  bool searching = false;

  Future<void> scan() async {
    setState(() {
      searching = true;
    });
    final result = await performBarcodeScan(
      context,
      barcodeOnly: widget.barcodeOnly,
    );
    if (!mounted) return;
    setState(() {
      searching = false;
    });
    if (result.food != null) {
      widget.onFood(result.food!);
    } else if (result.draft != null) {
      widget.onDraft?.call(result.draft!);
    } else if (result.barcode != null) {
      widget.onBarcode(result.barcode!);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!supportsBarcodeCamera) return const SizedBox.shrink();

    if (searching) {
      return const Padding(
        padding: EdgeInsets.all(8.0),
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    } else if (widget.text == true)
      return TextButton.icon(
        label: Text(context.l10n.scanBarcode),
        onPressed: scan,
        icon: const Icon(Icons.barcode_reader),
      );
    else {
      return IconButton(
        icon: const Icon(Icons.barcode_reader),
        onPressed: scan,
      );
    }
  }
}
