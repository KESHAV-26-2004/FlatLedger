import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../providers/app_config_provider.dart';

class MaintenanceBanner extends ConsumerWidget {
  const MaintenanceBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider).asData?.value;
    if (config == null || !config.readOnlyMode) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.engineering_rounded, color: Colors.amber, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              config.maintenanceMessage.isNotEmpty
                  ? config.maintenanceMessage
                  : 'View-only maintenance mode. Adding or editing is temporarily paused.',
              style: const TextStyle(fontSize: 13, color: Colors.amber),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> checkAndPromptAppUpdate({
  required BuildContext context,
  required WidgetRef ref,
}) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

  final config = await ref.read(appConfigProvider.future);
  if (config == null || config.apkUrl.isEmpty || !context.mounted) return;

  final currentBuild = await ref.read(installedBuildNumberProvider.future);
  if (!context.mounted || currentBuild >= config.latestBuildNumber) return;

  final isForced = currentBuild < config.minRequiredBuild;

  await showDialog<void>(
    context: context,
    barrierDismissible: !isForced,
    builder: (dialogContext) => PopScope(
      canPop: !isForced,
      child: AlertDialog(
        title: Text("Update Available (v${config.latestVersion})"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isForced
                  ? "A required update is available. Please download and install the latest version to continue."
                  : "A new version of FlatLedger is ready to download.",
            ),
            if (config.releaseNotes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                config.releaseNotes,
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ],
          ],
        ),
        actions: [
          if (!isForced)
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text("Later"),
            ),
          ElevatedButton.icon(
            icon: const Icon(Icons.download_rounded),
            label: const Text("Download APK"),
            onPressed: () async {
              final uri = Uri.tryParse(config.apkUrl);
              if (uri != null) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
              if (!isForced && dialogContext.mounted) {
                Navigator.pop(dialogContext);
              }
            },
          ),
        ],
      ),
    ),
  );
}
