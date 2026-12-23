import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../app/sure_tokens.dart';
import '../domain/widget_snapshot.dart';
import 'category_icon_table.dart';
import 'widgets/category_avatar.dart';

/// Width and height of the button pictures, in pixels (issue #67). The widgets
/// show them at up to about 72 dp; a Galaxy screen has about 3.5 pixels per dp,
/// so 256 px stays sharp. About 10 to 20 KB per PNG.
const int widgetTilePx = 256;

/// Without a category colour: a grey that reads on the light and the dark widget.
const Color _neutral = Color(0xFF808080);

/// Draws the small round picture of a shortcut button for the home-screen
/// widgets (issue #30), as PNG bytes, because a widget cannot use the app's icon
/// font. The same look as a category in the app (decision Q40, filled before):
/// the icon in the category's colour on a light tint of it. The tint is see-
/// through, so one picture fits the light and the dark widget.
///
/// [px] is the width and height in pixels. Returns null if the engine could not
/// make the picture (the widget then shows a warning sign instead).
Future<Uint8List?> renderWidgetTile(
  WidgetShortcut shortcut, {
  int px = widgetTilePx,
}) async {
  final size = px.toDouble();
  final Color color;
  final IconData? icon;
  switch (shortcut.tile) {
    case WidgetTileKind.category:
      color = parseHexColor(shortcut.colorHex) ?? _neutral;
      icon = sureCategoryIcons[shortcut.iconName];
    case WidgetTileKind.transfer:
      color = _neutral;
      icon = Icons.swap_horiz;
    case WidgetTileKind.problem:
      color = SureTokens.dark.destructive;
      icon = Icons.warning_amber;
    case WidgetTileKind.plain:
      color = _neutral;
      icon = null;
  }

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawCircle(
    Offset(size / 2, size / 2),
    size / 2,
    Paint()..color = color.withValues(alpha: 0.16),
  );
  final TextPainter painter;
  if (icon != null) {
    painter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: size * 0.5,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
  } else {
    painter = TextPainter(
      text: TextSpan(
        text: shortcut.letter,
        style: TextStyle(
          fontSize: size * 0.45,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
  }
  painter.layout();
  painter.paint(
    canvas,
    Offset((size - painter.width) / 2, (size - painter.height) / 2),
  );
  final picture = recorder.endRecording();
  try {
    final image = await picture.toImage(px, px);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data?.buffer.asUint8List();
  } catch (_) {
    return null;
  } finally {
    picture.dispose();
  }
}
