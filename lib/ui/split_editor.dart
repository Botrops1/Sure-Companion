import 'package:flutter/widgets.dart';

import '../domain/amount_input.dart';
import '../domain/split_lines.dart';

/// One row of the split part of the entry form: an amount typed by the user (or
/// filled in for the last row) and what the row is for: a category (split by
/// category) or an account (split by account, issue #69).
class SplitRow {
  SplitRow({this.choiceId, String text = '', this.manual = false})
    : amount = TextEditingController(text: text),
      _lastText = text;

  final TextEditingController amount;

  /// The category or the account of this row, or null while none is chosen.
  String? choiceId;

  /// The user typed in this row's amount field. Only matters for the last row:
  /// the form fills that one in by itself until the user has typed there
  /// ("manual edits allowed").
  bool manual;

  String _lastText;
}

/// What is still wrong with the rows when the user saves.
enum SplitProblem {
  /// The total amount above the rows is empty or not valid.
  needTotal,

  /// A row has no valid amount.
  needAmounts,

  /// A row has no category (or no account).
  needChoices,

  /// All rows are fine, but they do not add up to the total.
  sumMismatch,
}

/// The state and rules of the split rows in the entry form (the owner's rules
/// for splits, plan 14 "Split entries"):
///
/// - the first row starts with the category that was chosen, the second is
///   empty; every extra "+" adds one row at the bottom,
/// - once every row except the last has an amount, the last row is filled in
///   with what is left, until the user types in it themselves,
/// - fewer than two rows is no split: [remove] says so and the form goes back
///   to the plain category field,
/// - the rows must add up to the total exactly before the entry is saved.
///
/// It owns the text controllers of the amount fields. [onChanged] is called
/// after every change (the form repaints).
class SplitEditor {
  SplitEditor({
    required this.onChanged,
    required this.totalCents,
    required this.currency,
    required this.formatCents,
    String? firstChoice,
  }) {
    _add(SplitRow(choiceId: firstChoice));
    _add(SplitRow());
  }

  /// Rows made from a split that was saved before (editing an entry whose split
  /// has not reached the server yet). Every typed amount counts as typed.
  SplitEditor.fromLines(
    List<SplitLine> lines, {
    required VoidCallback onChanged,
    required int? Function() totalCents,
    required String Function() currency,
    required String Function(int cents) formatCents,
  }) : this.fromParts(
         [for (final l in lines) (l.categoryId, l.cents)],
         onChanged: onChanged,
         totalCents: totalCents,
         currency: currency,
         formatCents: formatCents,
       );

  /// Rows made from saved parts (a choice and an amount, either may be
  /// missing): a split category entry, or a draft split by account. A row with
  /// an amount counts as typed; the last row without one is filled in again.
  SplitEditor.fromParts(
    List<(String?, int?)> parts, {
    required this.onChanged,
    required this.totalCents,
    required this.currency,
    required this.formatCents,
  }) {
    for (final (id, cents) in parts) {
      _add(
        SplitRow(
          choiceId: id,
          text: cents == null ? '' : formatCents(cents),
          manual: cents != null,
        ),
      );
    }
    while (rows.length < SplitLines.minLines) {
      _add(SplitRow());
    }
    recompute();
  }

  final VoidCallback onChanged;

  /// The amount in the main field (the total), or null while it is empty or not
  /// valid.
  final int? Function() totalCents;

  /// The currency of the chosen account.
  final String Function() currency;

  /// An amount the way it is typed (`12,50`), for the fill-in.
  final String Function(int cents) formatCents;

  final List<SplitRow> rows = [];
  bool _filling = false;

  static const int maxRows = SplitLines.maxLines;

  bool get canAdd => rows.length < maxRows;

  void _add(SplitRow row) {
    rows.add(row);
    row.amount.addListener(() => _typed(row));
  }

  void _typed(SplitRow row) {
    final text = row.amount.text;
    // The controller also tells about the cursor moving; only text counts.
    if (_filling || text == row._lastText) return;
    row._lastText = text;
    if (identical(row, rows.last)) row.manual = text.trim().isNotEmpty;
    recompute();
    onChanged();
  }

  void _set(SplitRow row, String text) {
    _filling = true;
    row.amount.text = text;
    row._lastText = text;
    _filling = false;
  }

  SplitBalance balance() {
    final cur = currency();
    return SplitBalance(
      totalCents: totalCents(),
      amounts: [for (final r in rows) parseAmount(r.amount.text, cur).cents],
    );
  }

  /// Fills the last row in with what is left, when every other row has an
  /// amount, the total is known and the user has not typed in the last row. If
  /// nothing can be filled in the last row is emptied again (so it never shows
  /// an amount that no longer fits).
  void recompute() {
    final last = rows.last;
    if (last.manual) return;
    final cents = balance().autoLast;
    final text = cents == null ? '' : formatCents(cents);
    if (last.amount.text != text) _set(last, text);
  }

  /// "+": one more row at the bottom. A last row that was only filled in by the
  /// form is emptied first: it was a suggestion for the last part, and the new
  /// last row takes that job.
  void add() {
    if (!canAdd) return;
    final last = rows.last;
    if (!last.manual && last.amount.text.isNotEmpty) _set(last, '');
    _add(SplitRow());
    recompute();
    onChanged();
  }

  /// "X": takes row [index] away. Returns true when only one row is left: that
  /// is no split any more, and the caller goes back to the plain field (the
  /// row's category or account is [firstChoice]).
  bool remove(int index) {
    final removed = rows.removeAt(index);
    removed.amount.dispose();
    if (rows.length < SplitLines.minLines) {
      onChanged();
      return true;
    }
    // The new last row takes over the rest, but never replaces what the user
    // typed when there is not enough to compute it from.
    if (index == rows.length && balance().autoLast != null) {
      rows.last.manual = false;
    }
    recompute();
    onChanged();
    return false;
  }

  /// The category or account of the first row (or null).
  String? get firstChoice => rows.isEmpty ? null : rows.first.choiceId;

  void setChoice(int index, String? id) {
    rows[index].choiceId = id;
    onChanged();
  }

  /// A row holds text that is not a valid amount (an empty row is fine).
  bool get hasInvalidAmount {
    final cur = currency();
    return rows.any(
      (r) =>
          r.amount.text.trim().isNotEmpty &&
          parseAmount(r.amount.text, cur).cents == null,
    );
  }

  /// What is wrong, or null when the rows can be saved.
  SplitProblem? problem() {
    final bal = balance();
    if (bal.totalCents == null) return SplitProblem.needTotal;
    if (!bal.complete) return SplitProblem.needAmounts;
    if (rows.any((r) => r.choiceId == null)) {
      return SplitProblem.needChoices;
    }
    if (!bal.addsUp) return SplitProblem.sumMismatch;
    return null;
  }

  /// Each row's choice and amount, or null while [problem] is not null.
  List<(String, int)>? parts() {
    if (problem() != null) return null;
    final bal = balance();
    return [
      for (var i = 0; i < rows.length; i++)
        (rows[i].choiceId!, bal.amounts[i]!),
    ];
  }

  /// The category lines to save, or null while [problem] is not null.
  List<SplitLine>? lines() => parts()?.map((p) {
    final (id, cents) = p;
    return SplitLine(categoryId: id, cents: cents);
  }).toList();

  /// What a draft keeps of the rows: each row's choice and amount, whatever is
  /// missing (an empty or unreadable amount is null). The amount the form
  /// filled into the last row by itself is not kept: reopened, that row
  /// follows the total again.
  List<(String?, int?)> draftParts() {
    final bal = balance();
    return [
      for (var i = 0; i < rows.length; i++)
        (
          rows[i].choiceId,
          i == rows.length - 1 && !rows[i].manual ? null : bal.amounts[i],
        ),
    ];
  }

  /// Takes the choice out of every row whose choice [keep] refuses (an account
  /// that is gone or in another currency), and out of a row that repeats an
  /// earlier row's choice. The row then asks for a choice again. Returns true
  /// when something changed.
  bool clearChoices(bool Function(int index, String id) keep) {
    var changed = false;
    final seen = <String>{};
    for (var i = 0; i < rows.length; i++) {
      final id = rows[i].choiceId;
      if (id == null) continue;
      if (!keep(i, id) || !seen.add(id)) {
        rows[i].choiceId = null;
        changed = true;
      }
    }
    return changed;
  }

  /// Empties every amount that is not valid in [currency] (after the currency
  /// of the rows changed, a typed `12,50` may not fit any more), then fills
  /// the last row in again.
  void clearAmountsInvalidIn(String currency) {
    for (final row in rows) {
      final text = row.amount.text;
      if (text.trim().isNotEmpty && parseAmount(text, currency).cents == null) {
        _set(row, '');
        if (identical(row, rows.last)) row.manual = false;
      }
    }
    recompute();
    onChanged();
  }

  void dispose() {
    for (final row in rows) {
      row.amount.dispose();
    }
  }
}
