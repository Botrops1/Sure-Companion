import '../domain/shortcut.dart';
import 'accounts_controller.dart';
import 'entries_controller.dart';
import 'lookups_controller.dart';

/// What the phone knows right now, in the form `checkShortcut` wants. Shared by
/// the screens (warning on a button) and the home-screen widgets (warning tile).
///
/// The caller makes sure the three controllers have loaded: before that an empty
/// list would make everything look deleted.
ShortcutLookups shortcutLookupsOf(
  AccountsController accounts,
  EntriesController entries,
  LookupsController lookups,
) {
  final categoryIds = {for (final c in entries.categories) c.id};
  return ShortcutLookups(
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
  );
}
