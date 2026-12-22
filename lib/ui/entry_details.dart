import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../domain/date_period.dart';
import '../domain/entry.dart';
import '../domain/money.dart';
import '../domain/sure_date_format.dart';
import '../domain/transfer.dart';
import '../l10n/app_localizations.dart';
import '../state/accounts_controller.dart';
import '../state/entries_controller.dart';
import '../state/lookups_controller.dart';

/// The small line under an entry's name, the same in the history, on the home
/// screen and in "Waiting and problems": date, merchant, account, category, in
/// that order. The date is left out ([showDate]) under a day header.
String entryDetailLine(
  BuildContext context,
  Entry entry, {
  required bool showDate,
}) {
  final l10n = AppLocalizations.of(context);
  final accounts = context.watch<AccountsController>();
  final entries = context.watch<EntriesController>();
  final lookups = context.watch<LookupsController>();
  // Issue #59: with a note, the note is the big line and the merchant moves
  // to the small line; without one the name already is the merchant's.
  final merchantName = historyMerchantLine(
    entryName: entry.name,
    merchantName:
        lookups.merchantById(entry.merchantId)?.name ?? entry.newMerchantName,
  );
  final lines = entry.splitLines;
  // A split names every part with its amount: "Gifts 30,00 € + Household
  // 20,50 €".
  final categoryName = lines == null
      ? categoryText(l10n, entries, entry.categoryId)
      : [
          for (final line in lines)
            '${categoryText(l10n, entries, line.categoryId)} '
                '${accounts.money.format(Money(line.cents, entry.currency))}',
        ].join(' + ');
  return [
    if (showDate) dayText(entry.date, entries.dateFormat),
    ?merchantName,
    accounts.accountName(entry.accountId) ?? l10n.waitingUnknownAccount,
    categoryName,
  ].join(' · ');
}

/// The small lines of a transfer (its accounts are in the title): the date,
/// unless a day header has it, and a note the user typed.
List<String> transferDetailLines(
  BuildContext context,
  Transfer transfer, {
  required bool showDate,
}) {
  final accounts = context.watch<AccountsController>();
  final entries = context.watch<EntriesController>();
  final l10n = AppLocalizations.of(context);
  String? nameOf(Entry? half) => half == null
      ? null
      : accounts.accountName(half.accountId) ?? l10n.waitingUnknownAccount;
  final note = transfer.typedNote(
    fromName: nameOf(transfer.out),
    toName: nameOf(transfer.into),
  );
  return [if (showDate) dayText(transfer.date, entries.dateFormat), ?note];
}

/// A category's name with its parent. An entry can have none in Sure
/// ("Uncategorized", Sure's own word); that is not the same as one the phone
/// does not know.
String categoryText(
  AppLocalizations l10n,
  EntriesController entries,
  String? id,
) => id == null
    ? l10n.categoryUncategorized
    : entries.categoryLabel(id) ?? l10n.waitingUnknownCategory;

/// A stored `yyyy-MM-dd` in the family's date format.
String dayText(String iso, String pattern) {
  final date = parseIsoDate(iso);
  return date == null ? iso : formatSureDate(date, pattern);
}

/// The merchant to write in the small line of a history row (issue #59): only
/// when the big line is a note, that is, when it is not the merchant's own name.
String? historyMerchantLine({
  required String entryName,
  required String? merchantName,
}) {
  final merchant = merchantName?.trim();
  if (merchant == null || merchant.isEmpty) return null;
  if (entryName.trim().toLowerCase() == merchant.toLowerCase()) return null;
  return merchant;
}
