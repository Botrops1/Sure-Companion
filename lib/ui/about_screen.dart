import 'package:flutter/material.dart';

import '../app/app_info.dart';
import '../l10n/app_localizations.dart';
import 'widgets/page_padding.dart';

/// Public source repository (AGPL-3.0 requires the source to be available).
const String sourceCodeUrl = 'https://github.com/Botrops1/Sure-Companion';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key, required this.appInfo});

  final Future<AppInfo> appInfo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.aboutTitle)),
      body: FutureBuilder<AppInfo>(
        future: appInfo,
        builder: (context, snapshot) {
          final info = snapshot.data;
          return ListView(
            padding: pagePadding(context, const EdgeInsets.all(16)),
            children: [
              Text(l10n.appName, style: textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(l10n.aboutUnofficial, style: textTheme.bodyLarge),
              const SizedBox(height: 24),
              _InfoRow(
                label: l10n.aboutVersion,
                value: info == null
                    ? l10n.aboutLoading
                    : l10n.aboutVersionValue(info.version, info.buildNumber),
              ),
              _InfoRow(
                label: l10n.aboutBuildTime,
                value: info == null
                    ? l10n.aboutLoading
                    : (info.buildTime ?? l10n.aboutBuildTimeUnknown),
              ),
              _InfoRow(label: l10n.aboutLicence, value: l10n.aboutLicenceValue),
              _InfoRow(
                label: l10n.aboutSourceCode,
                value: sourceCodeUrl,
                selectable: true,
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => showLicensePage(
                  context: context,
                  applicationName: l10n.appName,
                  applicationVersion: info?.version,
                ),
                child: Text(l10n.aboutOpenSourceLicences),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.selectable = false,
  });

  final String label;
  final String value;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: textTheme.labelMedium),
          selectable
              ? SelectableText(value, style: textTheme.bodyLarge)
              : Text(value, style: textTheme.bodyLarge),
        ],
      ),
    );
  }
}
