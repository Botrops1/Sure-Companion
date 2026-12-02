import 'package:flutter/material.dart';

import '../app/theme.dart';

/// What kind of money movement an amount is (issue #29).
enum AmountKind { expense, income, transfer }

/// The colour of an amount in the history: expenses white, income green and
/// transfers blue. On the dark theme (the default) these are white and light
/// tints of green and blue; the light theme gets dark ones so they stay readable.
Color amountColor(BuildContext context, AmountKind kind) {
  final colors = AppColors.of(context);
  switch (kind) {
    case AmountKind.expense:
      return colors.expense ?? Theme.of(context).colorScheme.onSurface;
    case AmountKind.income:
      return colors.income;
    case AmountKind.transfer:
      return colors.transfer;
  }
}
