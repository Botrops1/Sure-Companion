import 'package:flutter/material.dart';

import '../../domain/category.dart';
import '../category_icon_table.dart';

/// A colour from a Sure hex text such as `#e99537`, or null if it is not one.
Color? parseHexColor(String? text) {
  if (text == null) return null;
  final match = RegExp(r'^#([0-9a-fA-F]{6})$').firstMatch(text.trim());
  if (match == null) return null;
  return Color(0xFF000000 | int.parse(match.group(1)!, radix: 16));
}

/// Black or white, whichever reads better on [background].
Color onColor(Color background) =>
    ThemeData.estimateBrightnessForColor(background) == Brightness.dark
    ? Colors.white
    : Colors.black;

/// The round badge of a category: its Lucide icon in Sure's colour on a light
/// tint of that colour, like Sure's own badge on a phone (issue #101; a filled
/// circle with a white icon before). The first letter of the name stands in
/// when the icon is not one the app has (plan 1, question 3). Decoration only:
/// the name is always shown next to it.
class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar(this.category, {super.key, this.size = 40});

  final EntryCategory category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = parseHexColor(category.color);
    final foreground = color ?? scheme.onSurfaceVariant;
    final background = categoryTint(color, scheme);
    final icon = sureCategoryIcons[category.icon];
    final letter = category.name.trim().isEmpty
        ? '?'
        : String.fromCharCode(category.name.trim().runes.first).toUpperCase();
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        child: icon != null
            ? Icon(icon, size: size * 0.5, color: foreground)
            : Text(
                letter,
                style: TextStyle(
                  color: foreground,
                  fontSize: size * 0.42,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }
}

/// The background of a category badge: the category's colour at Sure's tint
/// strength over the screen's surface, or a neutral grey without a colour.
/// Opaque, so badges look the same on a card and on the page.
Color categoryTint(Color? color, ColorScheme scheme) {
  if (color == null) return scheme.surfaceContainerHighest;
  final strength = scheme.brightness == Brightness.dark ? 0.2 : 0.12;
  return Color.alphaBlend(color.withValues(alpha: strength), scheme.surface);
}

/// A small coloured dot, for tags (Sure gives each a colour).
class ColorDot extends StatelessWidget {
  const ColorDot(this.color, {super.key, this.size = 12});

  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
