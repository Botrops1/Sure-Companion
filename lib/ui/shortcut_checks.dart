import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../domain/category.dart';
import '../domain/merchant.dart';
import '../domain/money.dart';
import '../domain/shortcut.dart';
import '../l10n/app_localizations.dart';
import '../state/accounts_controller.dart';
import '../state/entries_controller.dart';
import '../state/lookups_controller.dart';
import 'entry_form_screen.dart';
import 'shortcut_editor_screen.dart';
import 'widgets/category_avatar.dart';

/// Does [shortcut] still point at things that exist? While a screen is drawn
/// ([listen] true) the controllers are watched, so the answer follows a
/// download. In a tap handler pass `listen: false`. Until the phone has read its
/// database nothing is flagged (an empty list would make everything look
/// deleted).
ShortcutProblems shortcutProblems(
  BuildContext context,
  Shortcut shortcut, {
  bool listen = true,
}) {
  T get<T extends ChangeNotifier>() =>
      listen ? context.watch<T>() : context.read<T>();
  final accounts = get<AccountsController>();
  final entries = get<EntriesController>();
  final lookups = get<LookupsController>();
  if (!accounts.loaded || !entries.loaded || !lookups.loaded) {
    return ShortcutProblems.none;
  }
  final categoryIds = {for (final c in entries.categories) c.id};
  return checkShortcut(
    shortcut,
    ShortcutLookups(
      // The form only offers accounts that are shown and that the server has.
      accountUsable: (id) {
        final account = accounts.accountById(id);
        return account != null && !account.isGone && account.selected;
      },
      categoryUsable: categoryIds.contains,
      merchantUsable: (id) {
        final merchant = lookups.merchantById(id);
        return merchant != null && !merchant.isGone;
      },
      tagUsable: (id) {
        final tag = lookups.tagById(id);
        return tag != null && !tag.isGone;
      },
    ),
  );
}

/// The parts of [shortcut] that are fine, as short texts for a list: the
/// accounts (a transfer reads "A → B"), category, merchant, note, amount and the
/// number of tags.
List<String> shortcutSummary(
  BuildContext context,
  Shortcut shortcut,
  ShortcutProblems problems,
) {
  final l10n = AppLocalizations.of(context);
  final accounts = context.watch<AccountsController>();
  final entries = context.watch<EntriesController>();
  final lookups = context.watch<LookupsController>();
  final account = shortcut.accountId;
  final toAccount = shortcut.toAccountId;
  final category = shortcut.categoryId;
  final merchant = shortcut.merchantId;
  final note = shortcut.note?.trim() ?? '';
  final okTags = shortcut.tagIds.length - problems.tagIds.length;
  final amount = shortcut.amountCents;
  final currency = shortcut.currency;
  final fromName = account == null || problems.account
      ? null
      : accounts.accountName(account);
  final toName = toAccount == null || problems.toAccount
      ? null
      : accounts.accountName(toAccount);
  return [
    if (shortcut.isTransfer && fromName != null && toName != null)
      l10n.shortcutSummaryTransfer(fromName, toName)
    else ...[
      ?fromName,
      ?toName,
    ],
    if (amount != null && currency != null && !problems.account)
      accounts.money.format(Money(amount, currency)),
    if (category != null && !problems.category)
      ?entries.categoryLabel(category),
    if (merchant != null && !problems.merchant)
      ?lookups.merchantById(merchant)?.name,
    if (shortcut.newMerchantName != null) shortcut.newMerchantName!,
    if (note.isNotEmpty) note,
    if (okTags > 0) l10n.shortcutSummaryTags(okTags),
  ];
}

/// The category of [shortcut] when it has one that is still there (it gives the
/// button its colour and icon), else null.
EntryCategory? shortcutCategory(
  BuildContext context,
  Shortcut shortcut,
  ShortcutProblems problems, {
  bool listen = true,
}) {
  final id = shortcut.categoryId;
  if (id == null || problems.category || shortcut.isTransfer) return null;
  final entries = listen
      ? context.watch<EntriesController>()
      : context.read<EntriesController>();
  for (final c in entries.categories) {
    if (c.id == id) return c;
  }
  return null;
}

/// The colour a shortcut's button is outlined in: its category's colour, or the
/// warning colour while something it uses is gone. Null = the theme's usual.
Color? shortcutOutline(
  BuildContext context,
  Shortcut shortcut,
  ShortcutProblems problems,
) {
  if (problems.any) return Theme.of(context).colorScheme.error;
  return parseHexColor(shortcutCategory(context, shortcut, problems)?.color);
}

/// The small picture before a shortcut's name: a warning while something is
/// gone, two arrows for a transfer, the coloured category icon for a shortcut
/// with a category, else nothing.
Widget? shortcutIcon(
  BuildContext context,
  Shortcut shortcut,
  ShortcutProblems problems, {
  double size = 24,
}) {
  final l10n = AppLocalizations.of(context);
  final scheme = Theme.of(context).colorScheme;
  if (problems.any) {
    return Icon(
      Icons.warning_amber,
      size: size,
      color: scheme.error,
      semanticLabel: l10n.shortcutsProblemMark,
    );
  }
  if (shortcut.isTransfer) {
    return Icon(
      Icons.swap_horiz,
      size: size,
      semanticLabel: l10n.entryTypeTransfer,
    );
  }
  final category = shortcutCategory(context, shortcut, problems);
  return category == null ? null : CategoryAvatar(category, size: size);
}

/// One sentence per broken part, in plain words.
List<String> shortcutProblemLines(
  AppLocalizations l10n,
  ShortcutProblems problems,
) => [
  if (problems.account) l10n.shortcutProblemAccount,
  if (problems.toAccount) l10n.shortcutProblemToAccount,
  if (problems.category) l10n.shortcutProblemCategory,
  if (problems.merchant) l10n.shortcutProblemMerchant,
  if (problems.tagIds.isNotEmpty)
    l10n.shortcutProblemTags(problems.tagIds.length),
];

/// What the entry form starts with for [shortcut], leaving out [problems].
ShortcutPrefill shortcutPrefill(
  BuildContext context,
  Shortcut shortcut,
  ShortcutProblems problems,
) {
  final merchants = context.read<LookupsController>().merchants;
  final accounts = context.read<AccountsController>();
  return prefillOf(
    shortcut,
    problems,
    existingMerchantId: (name) => merchantNamed(merchants, name)?.id,
    currencyOfAccount: (id) => accounts.accountById(id)?.currency,
  );
}

/// What a tap on a shortcut does: open the entry form filled in. When the
/// shortcut points at something that is gone, ask first: change the shortcut, or
/// use it without the missing parts (plan 14, M8). Nothing is changed by itself.
Future<void> openShortcut(BuildContext context, Shortcut shortcut) async {
  final problems = shortcutProblems(context, shortcut, listen: false);
  final navigator = Navigator.of(context);
  if (!problems.any) {
    await navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => EntryFormScreen(
          prefill: shortcutPrefill(context, shortcut, problems),
        ),
      ),
    );
    return;
  }
  final prefill = shortcutPrefill(context, shortcut, problems);
  final l10n = AppLocalizations.of(context);
  final choice = await showDialog<_ProblemChoice>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.shortcutProblemTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in shortcutProblemLines(l10n, problems))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(line),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_ProblemChoice.useAnyway),
          child: Text(l10n.shortcutProblemUseAnyway),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_ProblemChoice.fix),
          child: Text(l10n.shortcutProblemFix),
        ),
      ],
    ),
  );
  switch (choice) {
    case _ProblemChoice.fix:
      await navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => ShortcutEditorScreen(shortcutId: shortcut.id),
        ),
      );
    case _ProblemChoice.useAnyway:
      await navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => EntryFormScreen(prefill: prefill),
        ),
      );
    case null:
      break;
  }
}

enum _ProblemChoice { fix, useAnyway }
