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

/// The round tile of a category: Sure's colour with its Lucide icon, or the
/// first letter of the name when the icon is not one the app has (plan 1,
/// question 3). Decoration only: the name is always shown next to it.
class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar(this.category, {super.key, this.size = 40});

  final EntryCategory category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Theme.of(context).colorScheme.surfaceContainerHighest;
    final background = parseHexColor(category.color) ?? fallback;
    final foreground = onColor(background);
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
            ? Icon(icon, size: size * 0.55, color: foreground)
            : Text(
                letter,
                style: TextStyle(
                  color: foreground,
                  fontSize: size * 0.45,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }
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
          color: color ?? Theme.of(context).colorScheme.outline,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
