import 'dart:io';

import 'package:fit_book/image_capture.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Embedded preview reuses bytes during keyboard inset rebuilds',
      (tester) async {
    final bytes = File('assets/ic_launcher.png').readAsBytesSync();
    final source = encodeStoredImage(bytes);
    final replacement =
        Uri.dataFromBytes(bytes, mimeType: 'image/png').toString();

    Widget app(String path, double inset, int cacheWidth) => MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(viewInsets: EdgeInsets.only(bottom: inset)),
            child: Builder(
              builder: (context) => SizedBox(
                height: 200,
                width: 200,
                child: storedImage(
                  path,
                  cacheWidth: cacheWidth,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Text('image error'),
                ),
              ),
            ),
          ),
        );

    MemoryImage provider() =>
        (tester.widget<Image>(find.byType(Image)).image as ResizeImage)
            .imageProvider as MemoryImage;

    await tester.pumpWidget(app(source, 0, 200));
    final original = provider();
    for (final inset in [40.0, 120.0, 320.0, 0.0]) {
      await tester.pumpWidget(app(source, inset, 200));
      expect(provider().bytes, same(original.bytes));
      expect(provider(), original);
    }

    await tester.pumpWidget(app(source, 0, 400));
    expect(provider().bytes, same(original.bytes));
    await tester.pumpWidget(app(replacement, 0, 400));
    expect(provider().bytes, isNot(same(original.bytes)));
    expect(provider().bytes, orderedEquals(bytes));
    expect(find.byType(Image), findsOneWidget);
  });
}
