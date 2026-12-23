import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../core/utils/app_logger.dart';
import 'api_provider.dart';

class AppConfigModel {
  final bool readOnlyMode;
  final String maintenanceMessage;
  final String latestVersion;
  final int latestBuildNumber;
  final int minRequiredBuild;
  final String apkUrl;
  final String releaseNotes;

  const AppConfigModel({
    this.readOnlyMode = false,
    this.maintenanceMessage = '',
    this.latestVersion = '1.0.0',
    this.latestBuildNumber = 1,
    this.minRequiredBuild = 1,
    this.apkUrl = '',
    this.releaseNotes = '',
  });

  factory AppConfigModel.fromMap(Map<String, dynamic> map) {
    return AppConfigModel(
      readOnlyMode: map['readOnlyMode'] == true,
      maintenanceMessage: map['maintenanceMessage'] as String? ?? '',
      latestVersion: map['latestVersion'] as String? ?? '1.0.0',
      latestBuildNumber: (map['latestBuildNumber'] as num?)?.toInt() ?? 1,
      minRequiredBuild: (map['minRequiredBuild'] as num?)?.toInt() ?? 1,
      apkUrl: map['apkUrl'] as String? ?? '',
      releaseNotes: map['releaseNotes'] as String? ?? '',
    );
  }
}

final appConfigProvider = FutureProvider<AppConfigModel?>((ref) async {
  try {
    final api = ref.read(apiClientProvider);
    final res = await api
        .getPublic('/app-config')
        .timeout(const Duration(seconds: 8));
    return AppConfigModel.fromMap(res);
  } catch (e, stack) {
    AppLogger.error('AppConfig fetch failed', e, stack);
    return null;
  }
});

final installedBuildNumberProvider = FutureProvider<int>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    return int.tryParse(info.buildNumber) ?? 1;
  } catch (_) {
    return 1;
  }
});
