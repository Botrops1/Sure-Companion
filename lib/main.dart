import 'package:flutter/material.dart';

/// Injected at build time: --dart-define=BUILD_TIME=UTC timestamp
const String buildTime =
    String.fromEnvironment('BUILD_TIME', defaultValue: 'unknown (local build)');

void main() => runApp(const SureQuickEntryApp());

class SureQuickEntryApp extends StatelessWidget {
  const SureQuickEntryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sure Quick Entry',
      home: Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Sure Quick Entry – build test',
                  style: TextStyle(fontSize: 20)),
              const SizedBox(height: 12),
              Text('Build time: $buildTime'),
            ],
          ),
        ),
      ),
    );
  }
}
