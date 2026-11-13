/// One earlier note with how often and when it was used (plan 5.4).
class NoteCandidate {
  const NoteCandidate(this.text, this.useCount, this.lastUsedAt);

  final String text;
  final int useCount;
  final DateTime lastUsedAt;
}

/// Suggestions start after this many letters (plan 14, M6).
const int noteSuggestionMinLetters = 3;

/// At most this many are shown.
const int noteSuggestionLimit = 3;

/// Up to [limit] earlier notes that fit what the user has typed so far.
///
/// - Nothing before [noteSuggestionMinLetters] letters (after trimming).
/// - A note fits when it starts with the typed text, or when one of its words
///   does ("Brot" finds "Bäckerei Brot"). Case is ignored, also for letters like
///   Ä.
/// - A note identical to the typed text is not offered (nothing to complete).
/// - Notes that start with the typed text come first; then the most used, then
///   the most recent, then alphabetical.
List<String> suggestNotes(
  Iterable<NoteCandidate> candidates,
  String typed, {
  int limit = noteSuggestionLimit,
}) {
  final wanted = typed.trim().toLowerCase();
  if (wanted.runes.length < noteSuggestionMinLetters) return const [];
  final scored = <({NoteCandidate note, bool prefix})>[];
  for (final c in candidates) {
    final text = c.text.toLowerCase();
    if (text == wanted) continue;
    final prefix = text.startsWith(wanted);
    final wordStart =
        prefix || text.split(RegExp(r'\s+')).any((w) => w.startsWith(wanted));
    if (wordStart) scored.add((note: c, prefix: prefix));
  }
  scored.sort((a, b) {
    if (a.prefix != b.prefix) return a.prefix ? -1 : 1;
    final uses = b.note.useCount - a.note.useCount;
    if (uses != 0) return uses;
    final recent = b.note.lastUsedAt.compareTo(a.note.lastUsedAt);
    if (recent != 0) return recent;
    return a.note.text.compareTo(b.note.text);
  });
  return [for (final s in scored.take(limit)) s.note.text];
}

/// Is [name] worth remembering as a note? A transaction named after its
/// category or merchant (the automatic name, plan 5.3) is not a note the user
/// wrote, and an empty name is nothing.
bool isRememberableNote(
  String name, {
  String? categoryName,
  String? merchantName,
}) {
  final text = name.trim();
  if (text.isEmpty) return false;
  final lower = text.toLowerCase();
  for (final auto in [categoryName, merchantName]) {
    if (auto != null && auto.trim().toLowerCase() == lower) return false;
  }
  return true;
}
