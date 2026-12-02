import 'dart:async';

import 'package:flutter/material.dart';

/// Builds something that depends on how long ago [since] was, and builds it
/// again by itself every 30 seconds while it is on screen.
class ElapsedBuilder extends StatefulWidget {
  const ElapsedBuilder({
    super.key,
    required this.since,
    required this.now,
    required this.builder,
  });

  final DateTime since;

  /// The phone's clock (replaced in tests).
  final DateTime Function() now;
  final Widget Function(BuildContext context, Duration elapsed) builder;

  @override
  State<ElapsedBuilder> createState() => _ElapsedBuilderState();
}

class _ElapsedBuilderState extends State<ElapsedBuilder> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var elapsed = widget.now().difference(widget.since);
    if (elapsed.isNegative) elapsed = Duration.zero;
    return widget.builder(context, elapsed);
  }
}

/// A line of text that depends on how long ago [since] was, and counts up by
/// itself (every 30 seconds) while it is on screen.
class ElapsedText extends StatelessWidget {
  const ElapsedText({
    super.key,
    required this.since,
    required this.now,
    required this.builder,
    this.style,
  });

  final DateTime since;
  final DateTime Function() now;
  final String Function(Duration elapsed) builder;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => ElapsedBuilder(
    since: since,
    now: now,
    builder: (context, elapsed) => Text(builder(elapsed), style: style),
  );
}
