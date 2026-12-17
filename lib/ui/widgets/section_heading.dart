import 'package:flutter/material.dart';

/// The heading of a section of a screen ("Shortcuts", "Accounts", "Date", …):
/// small, the same on every screen (issue #86, interface review U9). Since
/// issue #101 in Sure's style: medium weight in the secondary text colour
/// (it was teal before). A screen reader announces it as a heading. Spacing
/// around it is the caller's.
class SectionHeading extends StatelessWidget {
  const SectionHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
