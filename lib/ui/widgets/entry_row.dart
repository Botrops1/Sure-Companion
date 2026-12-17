import 'package:flutter/material.dart';

import 'category_avatar.dart' show categoryTint, onColor;
import 'elapsed.dart';

/// What is special about an entry, shown as a small badge on its round icon
/// (issue #87, interface review U24).
enum EntryBadge {
  /// Saved on the phone, not sent yet: a clock.
  waiting,

  /// Stopped with a problem the user has to look at: an exclamation mark.
  attention,
}

/// The size of the round icon in front of an entry.
const double entryAvatarSize = 36;

/// At the largest text sizes the round icon would take the room of the
/// description (it would wrap letter by letter on a small phone), so it is left
/// out then. The category is still named in the second line, and a badge's
/// meaning is then written out (see [EntryRow.badgeText]).
bool showEntryAvatar(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1) < 1.5;

/// One entry, the same in the history, the Waiting list and the drafts on the
/// home screen (issue #87, interface review U7): the round icon, the title,
/// the small lines under it, and the amount on the right.
///
/// Not a ListTile: with large text the amount would take the room of the
/// description. The text gets the space; the amount keeps its size as long as
/// it fits in [amountShare] of the row and only an extreme one shrinks.
class EntryRow extends StatelessWidget {
  const EntryRow({
    super.key,
    required this.avatar,
    required this.title,
    required this.lines,
    required this.amount,
    required this.amountColor,
    this.status,
    this.badge,
    this.badgeText,
    this.elapsed,
    this.onTap,
    this.amountShare = 0.45,
  });

  /// The round icon (category, transfer, draft). Left out at the largest text
  /// sizes.
  final Widget avatar;
  final Widget title;

  /// The small lines under the title (already joined, e.g. "Wallet · Food").
  final List<String> lines;
  final String amount;
  final Color? amountColor;

  /// A line of its own under [lines], for what must be read (a problem, a
  /// read-only reason). Shown always.
  final Widget? status;

  final EntryBadge? badge;

  /// What [badge] or the icon means, in words ("From a notification"). Read
  /// by a screen reader; written on screen only when the round icon is left
  /// out.
  final String? badgeText;

  /// Like [badgeText], for a text that depends on how long ago something was
  /// ("Waiting · unsynced for 5 min"); it counts up while on screen.
  final ({
    DateTime since,
    DateTime Function() now,
    String Function(Duration) text,
  })?
  elapsed;
  final VoidCallback? onTap;
  final double amountShare;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final withAvatar = showEntryAvatar(context);
    final badge = this.badge;
    final badgeText = this.badgeText;
    final elapsed = this.elapsed;
    // Shown when the icon is left out; else only for a screen reader.
    Widget said(String text) => withAvatar
        ? Semantics(label: text, child: const SizedBox.shrink())
        : Text(text, style: textTheme.bodySmall);
    return InkWell(
      onTap: onTap,
      child: MergeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: LayoutBuilder(
            builder: (context, constraints) => Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (withAvatar)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: _WithBadge(badge: badge, child: avatar),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      title,
                      for (final line in lines)
                        Text(line, style: textTheme.bodySmall),
                      ?status,
                      if (badgeText != null) said(badgeText),
                      if (elapsed != null)
                        ElapsedBuilder(
                          since: elapsed.since,
                          now: elapsed.now,
                          builder: (context, d) => said(elapsed.text(d)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth * amountShare,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      amount,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: amountColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The round icon with a small badge at its lower right corner.
class _WithBadge extends StatelessWidget {
  const _WithBadge({required this.badge, required this.child});

  final EntryBadge? badge;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final badge = this.badge;
    if (badge == null) return child;
    final scheme = Theme.of(context).colorScheme;
    final (icon, background) = switch (badge) {
      EntryBadge.waiting => (Icons.schedule, scheme.secondaryContainer),
      EntryBadge.attention => (Icons.priority_high, scheme.error),
    };
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          right: -4,
          bottom: -4,
          child: ExcludeSemantics(
            child: Container(
              key: ValueKey('entry-badge-${badge.name}'),
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: background,
                shape: BoxShape.circle,
                border: Border.all(color: scheme.surface, width: 2),
              ),
              child: Icon(icon, size: 12, color: onColor(background)),
            ),
          ),
        ),
      ],
    );
  }
}

/// The round icon of an entry without a category (or one the phone does not
/// know), and of a draft: grey, so the rows still line up.
class PlainEntryAvatar extends StatelessWidget {
  const PlainEntryAvatar({super.key, this.icon = Icons.category_outlined});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        width: entryAvatarSize,
        height: entryAvatarSize,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: entryAvatarSize * 0.55,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// The round icon of a transfer: the same tinted badge as a category, in
/// [color], with the two arrows (issue #101).
class TransferAvatar extends StatelessWidget {
  const TransferAvatar({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: entryAvatarSize,
        height: entryAvatarSize,
        decoration: BoxDecoration(
          color: categoryTint(color, Theme.of(context).colorScheme),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.swap_horiz,
          size: entryAvatarSize * 0.5,
          color: color,
        ),
      ),
    );
  }
}
