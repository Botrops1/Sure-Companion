import 'package:flutter/material.dart';

/// A screen's main action, pinned under its content (issue #87, interface
/// review U8): full width, always in reach, and above the keyboard when the
/// screen puts it in its body (see [WithBottomActions]). An optional second,
/// quieter action (a text button) sits to its left.
class BottomActions extends StatelessWidget {
  const BottomActions({super.key, required this.primary, this.secondary});

  final Widget primary;
  final Widget? secondary;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final secondary = this.secondary;
    return Material(
      color: scheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              if (secondary != null) ...[
                Flexible(child: secondary),
                const SizedBox(width: 8),
              ],
              Expanded(flex: 2, child: primary),
            ],
          ),
        ),
      ),
    );
  }
}

/// [content] that scrolls, with [actions] pinned under it. Put it in a
/// Scaffold's body: the Scaffold makes the body smaller when the keyboard
/// opens, so the actions stay above the keyboard.
class WithBottomActions extends StatelessWidget {
  const WithBottomActions({
    super.key,
    required this.content,
    required this.actions,
  });

  final Widget content;
  final BottomActions actions;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(child: content),
      actions,
    ],
  );
}
