import 'package:flutter/material.dart';

/// A screen's main action, pinned under its content (issue #87, interface
/// review U8): full width, always in reach, and above the keyboard when the
/// screen puts it in its body (see [WithBottomActions]). An optional second,
/// quieter action (a text button) sits to its left.
class BottomActions extends StatelessWidget {
  const BottomActions({
    super.key,
    required this.primary,
    this.secondary,
    this.message,
  });

  final Widget primary;
  final Widget? secondary;

  /// A line above the buttons, for what a tap on [primary] has to say (a
  /// failed save): there it is always in view, wherever the form is scrolled.
  final Widget? message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final secondary = this.secondary;
    final message = this.message;
    // One height for the main button on every screen.
    const height = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(64, 52)),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    return Material(
      color: scheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (message != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: message,
                ),
              LayoutBuilder(
                builder: (context, constraints) => Row(
                  children: [
                    if (secondary != null) ...[
                      // As wide as its text, at most 40% of the row: the main
                      // button takes all the rest, so its edge lines up with
                      // the form above.
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: constraints.maxWidth * 0.4,
                        ),
                        child: secondary,
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: FilledButtonTheme(
                        data: FilledButtonThemeData(
                          style: height.merge(theme.filledButtonTheme.style),
                        ),
                        child: primary,
                      ),
                    ),
                  ],
                ),
              ),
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
