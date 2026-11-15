import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../domain/widget_snapshot.dart';
import 'category_icon_table.dart';
import 'widgets/category_avatar.dart';

/// Draws the small round picture of a shortcut button for the home-screen
/// widgets (issue #30): the same look as the category tile in the app, as PNG
/// bytes, because a widget cannot use the app's icon font.
///
/// [px] is the width and height in pixels. Returns null if the engine could not
/// make the picture (the widget then shows a plain letter tile instead).
Future<Uint8List?> renderWidgetTile(
  WidgetShortcut shortcut, {
  int px = 96,
}) async {
  final size = px.toDouble();
  final Color background;
  final IconData? icon;
  switch (shortcut.tile) {
    case WidgetTileKind.category:
      background = parseHexColor(shortcut.colorHex) ?? const Color(0xFF5F6B6A);
      icon = sureCategoryIcons[shortcut.iconName];
    case WidgetTileKind.transfer:
      background = const Color(0xFF5F6B6A);
      icon = Icons.swap_horiz;
    case WidgetTileKind.problem:
      background = const Color(0xFFB3261E);
      icon = Icons.warning_amber;
    case WidgetTileKind.plain:
      background = const Color(0xFF5F6B6A);
      icon = null;
  }
  final foreground = onColor(background);

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawCircle(
    Offset(size / 2, size / 2),
    size / 2,
    Paint()..color = background,
  );
  final TextPainter painter;
  if (icon != null) {
    painter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: size * 0.55,
          color: foreground,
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
          color: foreground,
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
