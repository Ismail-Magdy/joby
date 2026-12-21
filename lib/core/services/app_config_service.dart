import 'dart:async';
import 'dart:io';

import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AppConfigModel {
  final bool maintenanceMode;
  final String maintenanceMessage;
  final bool forceUpdateEnabled;
  final String minVersionAndroid;
  final String minVersionIos;
  final String updateMessage;
  final String updateUrlAndroid;
  final String updateUrlIos;

  const AppConfigModel({
    this.maintenanceMode = false,
    this.maintenanceMessage =
        "We are currently performing scheduled maintenance. Please check back soon",
    this.forceUpdateEnabled = false,
    this.minVersionAndroid = "1.0.0",
    this.minVersionIos = "1.0.0",
    this.updateMessage =
        "A new version of JOBY is available. Please update to continue.",
    this.updateUrlAndroid = "",
    this.updateUrlIos = "",
  });

  factory AppConfigModel.fromJson(Map<String, dynamic> json) {
    final rawMaint = (json['maintenance_message'] ?? '').toString().trim();
    final rawUpdate = (json['update_message'] ?? '').toString().trim();

    return AppConfigModel(
      maintenanceMode: json['maintenance_mode'] == true,
      maintenanceMessage: rawMaint.isNotEmpty
          ? rawMaint
          : "We are currently performing scheduled maintenance. Please check back soon",
      forceUpdateEnabled: json['force_update_enabled'] == true,
      minVersionAndroid: (json['min_version_android'] ?? '1.0.0').toString(),
      minVersionIos: (json['min_version_ios'] ?? '1.0.0').toString(),
      updateMessage: rawUpdate.isNotEmpty
          ? rawUpdate
          : "A new version of JOBY is available. Please update to continue.",
      updateUrlAndroid: (json['update_url_android'] ?? '').toString().trim(),
      updateUrlIos: (json['update_url_ios'] ?? '').toString().trim(),
    );
  }
}

class AppConfigCheckResult {
  final bool isMaintenance;
  final String maintenanceMessage;
  final bool isForceUpdate;
  final String updateMessage;
  final String updateUrl;

  const AppConfigCheckResult({
    this.isMaintenance = false,
    this.maintenanceMessage = '',
    this.isForceUpdate = false,
    this.updateMessage = '',
    this.updateUrl = '',
  });

  const AppConfigCheckResult.ok() : this();
}

class AppConfigService {
  AppConfigService._();

  /// Fetches `public.app_config` (`id = 1`). Fails open if offline or errored.
  static Future<AppConfigCheckResult> checkAppConfig(
    SupabaseClient client,
  ) async {
    try {
      final row = await client
          .from('app_config')
          .select()
          .eq('id', 1)
          .maybeSingle()
          .timeout(const Duration(seconds: 5));

      if (row == null) return const AppConfigCheckResult.ok();

      final config = AppConfigModel.fromJson(row);

      if (config.maintenanceMode) {
        return AppConfigCheckResult(
          isMaintenance: true,
          maintenanceMessage: config.maintenanceMessage,
        );
      }

      if (config.forceUpdateEnabled) {
        final packageInfo = await PackageInfo.fromPlatform();
        final currentVersion = packageInfo.version;
        final isIos = Platform.isIOS;
        final minVersion = isIos
            ? config.minVersionIos
            : config.minVersionAndroid;
        final updateUrl = isIos
            ? config.updateUrlIos
            : config.updateUrlAndroid;

        if (_isVersionLower(currentVersion, minVersion)) {
          return AppConfigCheckResult(
            isForceUpdate: true,
            updateMessage: config.updateMessage,
            updateUrl: updateUrl,
          );
        }
      }

      return const AppConfigCheckResult.ok();
    } catch (_) {
      // Fail open so offline / network issues never block startup
      return const AppConfigCheckResult.ok();
    }
  }

  static bool _isVersionLower(String current, String minimum) {
    List<int> parse(String v) {
      final clean = v.split('+').first.trim();
      final parts = clean.split('.');
      return List.generate(3, (i) {
        if (i >= parts.length) return 0;
        return int.tryParse(parts[i].replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
      });
    }

    final curr = parse(current);
    final min = parse(minimum);
    for (int i = 0; i < 3; i++) {
      if (curr[i] < min[i]) return true;
      if (curr[i] > min[i]) return false;
    }
    return false;
  }
}
