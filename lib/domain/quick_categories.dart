import 'category.dart';

/// The most used categories for the quick chips in the entry form (issue #36),
/// most used first; equal use falls back to the name. Categories that were
/// never used are left out, and so are categories the server dropped.
List<EntryCategory> mostUsedCategories(
  Iterable<EntryCategory> categories,
  Map<String, int> usage,
) {
  final used = [
    for (final c in categories)
      if (!c.isGone && (usage[c.id] ?? 0) > 0) c,
  ];
  used.sort((a, b) {
    final d = (usage[b.id] ?? 0) - (usage[a.id] ?? 0);
    return d != 0 ? d : a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });
  return used;
}

/// How many chips (from the start of the list, in order) fit into [maxLines]
/// lines of [available] width. [widths] are the chips' widths; [spacing] is the
/// gap between two chips in a line. A chip wider than a line is counted as one
/// full line. Stops at the first chip that no longer fits, so the chips shown
/// are always the most used ones.
int chipsThatFit(
  List<double> widths, {
  required double available,
  required double spacing,
  required int maxLines,
}) {
  var line = 1;
  var used = 0.0;
  var count = 0;
  for (final raw in widths) {
    final w = raw > available ? available : raw;
    final needed = used == 0 ? w : used + spacing + w;
    if (needed <= available) {
      used = needed;
    } else {
      line++;
      if (line > maxLines) break;
      used = w;
    }
    count++;
  }
  return count;
}
