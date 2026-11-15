import 'package:flutter/material.dart';

/// What kind of money movement an amount is (issue #29).
enum AmountKind { expense, income, transfer }

/// The colour of an amount in the history: expenses white, income green and
/// transfers blue. On the dark theme (the default) these are white and light
/// tints of green and blue; the light theme gets dark ones so they stay readable.
Color amountColor(BuildContext context, AmountKind kind) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  switch (kind) {
    case AmountKind.expense:
      return dark ? Colors.white : Theme.of(context).colorScheme.onSurface;
    case AmountKind.income:
      return dark ? Colors.green.shade400 : Colors.green.shade800;
    case AmountKind.transfer:
      return dark ? Colors.blue.shade300 : Colors.blue.shade800;
  }
}
