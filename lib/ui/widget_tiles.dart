import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../domain/widget_snapshot.dart';
import 'category_icon_table.dart';
import 'widgets/category_avatar.dart';

/// Width and height of the button pictures, in pixels (issue #67). The widgets
/// show them at up to about 72 dp; a Galaxy screen has about 3.5 pixels per dp,
/// so 256 px stays sharp. About 10 to 20 KB per PNG.
const int widgetTilePx = 256;

/// Draws the small round picture of a shortcut button for the home-screen
/// widgets (issue #30): the same look as the category tile in the app, as PNG
/// bytes, because a widget cannot use the app's icon font.
///
/// [px] is the width and height in pixels. Returns null if the engine could not
/// make the picture (the widget then shows a plain letter tile instead).
Future<Uint8List?> renderWidgetTile(
  WidgetShortcut shortcut, {
  int px = widgetTilePx,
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

/// The most that is written on the drafts button; more shows "99+".
const int draftsBadgeMax = 99;

/// Draws the picture of the drafts button for the home-screen widgets (issue
/// #57): grey with no drafts waiting; green with the number on a white badge
/// when some wait. PNG bytes, [px] pixels square; null if the engine could not
/// make it.
Future<Uint8List?> renderDraftsTile(int count, {int px = widgetTilePx}) async {
  final size = px.toDouble();
  final waiting = count > 0;
  final background = waiting
      ? const Color(0xFF2E7D32)
      : const Color(0xFF5F6B6A);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawCircle(
    Offset(size / 2, size / 2),
    size / 2,
    Paint()..color = background,
  );
  final icon = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(Icons.edit_note.codePoint),
      style: TextStyle(
        fontFamily: Icons.edit_note.fontFamily,
        package: Icons.edit_note.fontPackage,
        fontSize: size * 0.58,
        color: Colors.white,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  icon.paint(canvas, Offset((size - icon.width) / 2, (size - icon.height) / 2));
  if (waiting) {
    // The number on a white badge in the top right corner.
    final label = count > draftsBadgeMax ? '$draftsBadgeMax+' : '$count';
    final number = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontSize: size * (label.length > 2 ? 0.26 : 0.32),
          fontWeight: FontWeight.w700,
          color: const Color(0xFF1B5E20),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final radius = (number.width / 2 + size * 0.07).clamp(
      size * 0.17,
      size * 0.3,
    );
    final center = Offset(size - radius, radius);
    canvas.drawCircle(center, radius, Paint()..color = Colors.white);
    number.paint(
      canvas,
      Offset(center.dx - number.width / 2, center.dy - number.height / 2),
    );
  }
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
