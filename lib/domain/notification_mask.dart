import 'entry.dart';
import 'money.dart';

/// How a watched app's notification is read (plan "Drafts and payment
/// notifications", decision Q25). A pattern is the message as it looks, with
/// `{amount}`, `{merchant}` and `*` where the text changes. Case and the number
/// of spaces do not matter, and a pattern may match a part of the text.
class NotificationMask {
  const NotificationMask({
    required this.id,
    required this.package,
    required this.position,
    required this.type,
    this.titlePattern,
    this.textPattern,
    this.accountId,
    this.categoryId,
  });

  final String id;

  /// The watched app this mask belongs to.
  final String package;
  final int position;

  /// Matched against the notification's title. Null = not checked.
  final String? titlePattern;

  /// Matched against the notification's text. Null = not checked.
  final String? textPattern;

  /// `expense` or `income`.
  final EntryType type;

  /// Prefilled in the draft (optional).
  final String? accountId;
  final String? categoryId;
}

/// What the mask editor hands over to be saved.
class NotificationMaskDraft {
  const NotificationMaskDraft({
    required this.type,
    this.titlePattern,
    this.textPattern,
    this.accountId,
    this.categoryId,
  });

  final String? titlePattern;
  final String? textPattern;
  final EntryType type;
  final String? accountId;
  final String? categoryId;
}

/// An app whose notifications are read.
class WatchedApp {
  const WatchedApp({
    required this.package,
    required this.label,
    required this.reminderDrafts,
  });

  /// Android package name. Never logged.
  final String package;

  /// The app's name. For display only.
  final String label;

  /// When no mask matches: make a draft with only the date and the text.
  final bool reminderDrafts;
}

/// Why a pair of patterns cannot be saved.
enum MaskProblem {
  /// Neither a title nor a text pattern.
  empty,

  /// `{amount}` appears more than once (in the title and text together).
  twoAmounts,

  /// `{merchant}` appears more than once.
  twoMerchants,

  /// A `{` or `}` that is not part of `{amount}` or `{merchant}`.
  unknownPlaceholder,
}

/// Checks the two patterns of a mask before they are saved. Null = fine.
MaskProblem? checkMaskPatterns(String? titlePattern, String? textPattern) {
  final title = _blankToNull(titlePattern);
  final text = _blankToNull(textPattern);
  if (title == null && text == null) return MaskProblem.empty;
  final both = '${title ?? ''}\n${text ?? ''}'.toLowerCase();
  if (_count(both, _amountTag) > 1) return MaskProblem.twoAmounts;
  if (_count(both, _merchantTag) > 1) return MaskProblem.twoMerchants;
  final rest = both.replaceAll(_amountTag, '').replaceAll(_merchantTag, '');
  if (rest.contains('{') || rest.contains('}')) {
    return MaskProblem.unknownPlaceholder;
  }
  return null;
}

/// What a mask read from one notification.
class NotificationReading {
  const NotificationReading({
    required this.mask,
    this.amountText,
    this.currency,
    this.merchant,
  });

  /// The mask that matched.
  final NotificationMask mask;

  /// The number as it stood in the text (`1.234,56`), or null when the mask
  /// has no `{amount}`. Turn it into cents with [notificationAmountCents] once
  /// the currency is known.
  final String? amountText;

  /// The currency named next to the amount (`€` → `EUR`), or null.
  final String? currency;

  /// The text at `{merchant}`, cleaned, or null.
  final String? merchant;
}

/// Tries [masks] in their order on one notification; the first one whose set
/// patterns all match wins. Null when none matches.
NotificationReading? readNotification(
  List<NotificationMask> masks,
  String title,
  String text,
) {
  final ordered = [...masks]..sort((a, b) => a.position.compareTo(b.position));
  for (final mask in ordered) {
    final reading = readWithMask(mask, title, text);
    if (reading != null) return reading;
  }
  return null;
}

/// [mask] on one notification, or null when it does not match.
NotificationReading? readWithMask(
  NotificationMask mask,
  String title,
  String text,
) {
  if (checkMaskPatterns(mask.titlePattern, mask.textPattern) != null) {
    return null;
  }
  final parts = <_PatternMatch>[];
  for (final (pattern, subject) in [
    (mask.titlePattern, title),
    (mask.textPattern, text),
  ]) {
    final p = _blankToNull(pattern);
    if (p == null) continue;
    final match = _matchPattern(p, subject);
    if (match == null) return null;
    parts.add(match);
  }
  String? amount;
  String? currency;
  String? merchant;
  for (final m in parts) {
    amount ??= m.amount;
    currency ??= m.currency;
    merchant ??= m.merchant;
  }
  return NotificationReading(
    mask: mask,
    amountText: amount,
    currency: currency,
    merchant: merchant,
  );
}

/// The amount of a notification in minor units of [currency], read without a
/// `double` (CLAUDE.md). The last `.` or `,` followed by one or two digits is
/// the decimal point; every other separator (also a single one followed by
/// three digits) is a thousands separator. Null when the number cannot be an
/// amount in [currency] (zero, too many decimals, more than 10 whole digits).
int? notificationAmountCents(String amountText, String currency) {
  final cleaned = amountText.replaceAll(RegExp(r"[\s'  ]"), '');
  if (!RegExp(r'^[0-9.,]+$').hasMatch(cleaned)) return null;
  final last = cleaned.lastIndexOf(RegExp(r'[.,]'));
  var whole = cleaned;
  var fraction = '';
  if (last >= 0) {
    final after = cleaned.substring(last + 1);
    if (after.length == 1 || after.length == 2) {
      whole = cleaned.substring(0, last);
      fraction = after;
    }
  }
  whole = whole.replaceAll(RegExp(r'[.,]'), '');
  final digits = minorUnitDigits(currency);
  if (fraction.length > digits) return null;
  whole = whole.replaceFirst(RegExp(r'^0+'), '');
  if (whole.length > 10) return null;
  final cents = int.parse(
    '${whole.isEmpty ? '0' : whole}${fraction.padRight(digits, '0')}',
  );
  return cents == 0 ? null : cents;
}

// ---- the pattern engine ----------------------------------------------------

final RegExp _amountTag = RegExp(r'\{amount\}', caseSensitive: false);
final RegExp _merchantTag = RegExp(r'\{merchant\}', caseSensitive: false);

/// Currency signs and the ISO code they stand for. `kr` is left out on
/// purpose: it is Swedish, Norwegian or Danish.
const Map<String, String> _currencySigns = {
  '€': 'EUR',
  r'$': 'USD',
  '£': 'GBP',
  '¥': 'JPY',
  '₹': 'INR',
  'zł': 'PLN',
  'kč': 'CZK',
  '₴': 'UAH',
  '₺': 'TRY',
};

/// Codes recognised next to an amount. Only real codes, so that an ordinary
/// three-letter word ("for", "via") is never taken for a currency.
const List<String> _currencyCodes = [
  'EUR', 'USD', 'GBP', 'CHF', 'PLN', 'CZK', 'HUF', 'RON', 'BGN', 'SEK', //
  'NOK', 'DKK', 'ISK', 'JPY', 'CNY', 'INR', 'CAD', 'AUD', 'NZD', 'UAH', //
  'TRY', 'RSD', 'BAM', 'MKD', 'ALL', 'MDL', 'GEL', 'ILS', 'ZAR', 'BRL', //
  'MXN', 'SGD', 'HKD', 'KRW', 'AED',
];

final String _currencyAlternatives = [
  for (final sign in _currencySigns.keys) RegExp.escape(sign),
  for (final code in _currencyCodes) '$code(?![A-Za-z])',
].join('|');

/// A number as notifications write it: `12,50`, `1.234,56`, `1 234.56`, `12`.
const String _number =
    r"\d{1,3}(?:[.,'   ]\d{3})+(?:[.,]\d{1,2})?|\d+(?:[.,]\d{1,2})?";

final String _amountRegex =
    '(?:(?<cur1>$_currencyAlternatives)\\s?)?[-−+]?\\s?'
    '(?<num>$_number)'
    '(?:\\s?(?<cur2>$_currencyAlternatives))?';

class _PatternMatch {
  const _PatternMatch({this.amount, this.currency, this.merchant});
  final String? amount;
  final String? currency;
  final String? merchant;
}

final Map<String, RegExp> _compiled = {};

RegExp _compile(String pattern) => _compiled.putIfAbsent(pattern, () {
  final out = StringBuffer();
  final tokens = RegExp(
    r'\{amount\}|\{merchant\}|\*|\s+',
    caseSensitive: false,
  );
  var index = 0;
  final trimmed = pattern.trim();
  final matches = tokens.allMatches(trimmed).toList();
  for (var i = 0; i < matches.length; i++) {
    final m = matches[i];
    out.write(RegExp.escape(trimmed.substring(index, m.start)));
    final token = m[0]!.toLowerCase();
    if (token == '{amount}') {
      out.write(_amountRegex);
    } else if (token == '{merchant}') {
      // Lazy, unless it is the last thing in the pattern: then it takes the
      // rest of the line.
      final isLast = m.end == trimmed.length;
      out.write(isLast ? r'(?<merchant>[^\n]+)' : r'(?<merchant>[^\n]+?)');
    } else if (token == '*') {
      out.write(r'[\s\S]*?');
    } else {
      out.write(r'\s+');
    }
    index = m.end;
  }
  out.write(RegExp.escape(trimmed.substring(index)));
  return RegExp(out.toString(), caseSensitive: false, unicode: true);
});

_PatternMatch? _matchPattern(String pattern, String subject) {
  final RegExpMatch? match;
  try {
    match = _compile(pattern).firstMatch(subject);
  } on FormatException {
    return null;
  }
  if (match == null) return null;
  final names = match.groupNames.toSet();
  String? group(String name) =>
      names.contains(name) ? match!.namedGroup(name) : null;
  final rawCurrency = group('cur1') ?? group('cur2');
  final merchant = group('merchant')?.replaceAll(RegExp(r'\s+'), ' ').trim();
  return _PatternMatch(
    amount: group('num'),
    currency: rawCurrency == null ? null : _currencyCode(rawCurrency),
    merchant: merchant == null || merchant.isEmpty
        ? null
        : (merchant.length > 100 ? merchant.substring(0, 100) : merchant),
  );
}

String? _currencyCode(String raw) {
  final lower = raw.toLowerCase();
  return _currencySigns[lower] ?? raw.toUpperCase();
}

String? _blankToNull(String? text) =>
    text == null || text.trim().isEmpty ? null : text;

int _count(String text, RegExp tag) => tag.allMatches(text).length;
