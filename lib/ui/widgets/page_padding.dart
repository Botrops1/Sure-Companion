import 'package:flutter/widgets.dart';

/// The padding of a page that scrolls to the bottom edge of the screen:
/// [base], plus the room Android's own button bar takes there. A list with its
/// own padding does not leave that room by itself, so the last row or button
/// ended up under the bar. Screens with a pinned button do not need it: that
/// bar leaves the room.
EdgeInsets pagePadding(BuildContext context, EdgeInsets base) =>
    base.copyWith(bottom: base.bottom + MediaQuery.paddingOf(context).bottom);
