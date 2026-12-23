// Issue #67: the button pictures of the home-screen widgets are drawn at 256 px
// so they stay sharp on dense screens and on bigger buttons.

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/widget_snapshot.dart';
import 'package:sure_companion/ui/widget_tiles.dart';

/// Width and height from a PNG's IHDR header.
(int, int) _pngSize(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  return (data.getUint32(16), data.getUint32(20));
}

void main() {
  testWidgets('a shortcut picture is a 256 px PNG', (tester) async {
    final bytes = await tester.runAsync(
      () => renderWidgetTile(
        const WidgetShortcut(
          id: 's1',
          label: 'Test Groceries',
          tile: WidgetTileKind.plain,
          letter: 'T',
        ),
      ),
    );
    expect(bytes, isNotNull);
    expect(bytes!.sublist(1, 4), 'PNG'.codeUnits);
    expect(_pngSize(bytes), (widgetTilePx, widgetTilePx));
    expect(widgetTilePx, 256);
  });

  testWidgets('the tint is see-through and the sign is not, so one picture '
      'fits the light and the dark widget (Q40)', (tester) async {
    await tester.runAsync(() async {
      final bytes = await renderWidgetTile(
        const WidgetShortcut(
          id: 's1',
          label: 'Test Groceries',
          tile: WidgetTileKind.category,
          colorHex: '#e99537',
          iconName: 'utensils',
          letter: 'T',
        ),
      );
      final codec = await ui.instantiateImageCodec(bytes!);
      final image = (await codec.getNextFrame()).image;
      final pixels = (await image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      ))!;
      int alphaAt(int x, int y) => pixels.getUint8((y * 256 + x) * 4 + 3);
      expect(alphaAt(0, 0), 0, reason: 'outside the circle');
      expect(alphaAt(20, 128), closeTo(0.16 * 255, 2), reason: 'the tint');
      expect(
        [for (var x = 64; x < 192; x++) alphaAt(x, 128)]
            .reduce((a, b) => a > b ? a : b),
        255,
        reason: 'the icon',
      );
    });
  });
}
