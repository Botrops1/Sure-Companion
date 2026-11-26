import 'merchant.dart';

/// A merchant that looks like a name read from a notification (issue #60).
class MerchantMatch {
  const MerchantMatch(this.merchant, this.score);

  final EntryMerchant merchant;

  /// 0 to 100; higher is closer. Only used to sort.
  final int score;
}

/// At most this many look-alikes are offered.
const int merchantMatchLimit = 4;

/// Words that say where or how a shop sells, not which shop it is. They are
/// ignored when two names are compared ("Amazon Europe" fits "Amazon").
const Set<String> _noiseWords = {
  'europe', 'eu', 'de', 'uk', 'us', 'int', 'intl', 'international', 'global',
  'gmbh', 'ag', 'ltd', 'llc', 'inc', 'corp', 'co', 'sa', 'bv', 'sarl', 'se',
  'www', 'com', 'net', 'org', 'shop', 'store', 'online', 'payments', 'payment',
  'pay', 'the', 'and', 'und', 'sp', 'zoo', //
};

/// The merchants that look like [original], closest first, at most [limit].
///
/// An exact match (ignoring case, accents and punctuation) is not "similar": it
/// is returned with score 100 so the caller can tell it apart. Otherwise the
/// names are cut into words, noise words ("Europe", "GmbH", ...) are dropped and
/// the first rule that fits gives the score:
///
/// 1. Same words after dropping noise: 90.
/// 2. All words of one name are words of the other ("Amazon" in "Amazon Prime
///    Video"): 80, minus 2 for each extra word.
/// 3. One name starts with the other, at least 3 letters ("Starbu" / "Starbucks"):
///    70.
/// 4. A small spelling difference (edit distance at most 1 for up to 6 letters,
///    at most 2 for longer ones): 60.
///
/// Gone merchants are never offered. Ties are sorted by name.
List<MerchantMatch> similarMerchants(
  Iterable<EntryMerchant> merchants,
  String original, {
  int limit = merchantMatchLimit,
}) {
  final wanted = _words(original);
  if (wanted.core.isEmpty) return const [];
  final found = <MerchantMatch>[];
  for (final m in merchants) {
    if (m.isGone) continue;
    final score = _score(wanted, _words(m.name));
    if (score > 0) found.add(MerchantMatch(m, score));
  }
  found.sort((a, b) {
    final byScore = b.score - a.score;
    if (byScore != 0) return byScore;
    return a.merchant.name.toLowerCase().compareTo(
      b.merchant.name.toLowerCase(),
    );
  });
  return found.take(limit).toList();
}

class _Words {
  const _Words(this.all, this.core);

  /// Every word, lower case, without accents.
  final List<String> all;

  /// The words without the noise words (or all when only noise is left).
  final List<String> core;

  String get joined => core.join(' ');
}

int _score(_Words a, _Words b) {
  if (a.core.isEmpty || b.core.isEmpty) return 0;
  if (a.all.join(' ') == b.all.join(' ')) return 100;
  if (a.joined == b.joined) return 90;
  final small = a.core.length <= b.core.length ? a : b;
  final large = identical(small, a) ? b : a;
  if (small.core.every(large.core.contains)) {
    final extra = large.core.length - small.core.length;
    return 80 - 2 * extra;
  }
  final x = a.joined;
  final y = b.joined;
  final shorter = x.length <= y.length ? x : y;
  final longer = identical(shorter, x) ? y : x;
  if (shorter.length >= 3 && longer.startsWith(shorter)) return 70;
  final allowed = longer.length <= 6 ? 1 : 2;
  if (shorter.length >= 4 && _distance(x, y) <= allowed) return 60;
  return 0;
}

_Words _words(String name) {
  final folded = _foldAccents(name.toLowerCase())
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim();
  final all = folded.isEmpty ? <String>[] : folded.split(' ');
  final core = [
    for (final w in all)
      if (!_noiseWords.contains(w)) w,
  ];
  return _Words(all, core.isEmpty ? all : core);
}

const Map<String, String> _accents = {
  'a': 'àáâãäåā', 'c': 'çćč', 'd': 'ď', 'e': 'èéêëēě', 'i': 'ìíîïī',
  'l': 'ł', 'n': 'ñńň', 'o': 'òóôõöøō', 'r': 'ř', 's': 'śšß', 't': 'ť',
  'u': 'ùúûüūů', 'y': 'ýÿ', 'z': 'žźż', //
};

final Map<String, String> _folded = {
  for (final e in _accents.entries)
    for (final rune in e.value.runes) String.fromCharCode(rune): e.key,
};

String _foldAccents(String text) => text.splitMapJoin(
  RegExp(r'.', dotAll: true),
  onMatch: (m) => _folded[m[0]!] ?? m[0]!,
);

/// Levenshtein distance (insert, delete, change one letter).
int _distance(String a, String b) {
  if (a == b) return 0;
  var previous = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final row = List<int>.filled(b.length + 1, 0)..[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      final best = [
        previous[j] + 1,
        row[j - 1] + 1,
        previous[j - 1] + cost,
      ].reduce((x, y) => x < y ? x : y);
      row[j] = best;
    }
    previous = row;
  }
  return previous[b.length];
}
