// Issue #67: the button pictures of the home-screen widgets are drawn at 256 px
// so they stay sharp on dense screens and on bigger buttons.

import 'dart:typed_data';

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

  testWidgets('the drafts picture is a 256 px PNG, with and without drafts', (
    tester,
  ) async {
    for (final count in [0, 3, 120]) {
      final bytes = await tester.runAsync(() => renderDraftsTile(count));
      expect(bytes, isNotNull);
      expect(_pngSize(bytes!), (256, 256));
    }
  });
}
