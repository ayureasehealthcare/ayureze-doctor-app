import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../helpers/logger.dart';
import '../localization/language_model.dart';
import '../retrofit/apis.dart';
import 'core_auth.dart';

/// "Update required": the gate's public `auth/config` answers `min_build`,
/// the oldest doctor-app build still allowed (GUARD_MIN_BUILD_DOCTOR on the
/// VPS; 0 = any). Below it the app shows [UpdateRequiredScreen] over
/// everything until the doctor installs a newer build.
///
/// Fails open: no network, a bad answer or an unknown own build never
/// blocks the app (the gate still refuses what it must).
abstract class AppUpdate {
  /// Where doctor builds are published (the update button opens it) when
  /// the gate doesn't send its own `update_url`.
  static const defaultUpdateUrl =
      'https://github.com/ayureasehealthcare/ayureze-doctor-app/releases/latest';

  /// True while this build is older than the gate's minimum.
  static final ValueNotifier<bool> required = ValueNotifier<bool>(false);

  /// The link the update button opens (gate's `update_url` if it is https).
  static String updateUrl = defaultUpdateUrl;

  static int? _ownBuild;

  /// For tests: this app's build number (null: read it from the platform).
  @visibleForTesting
  static int? debugOwnBuild;

  /// Whether [own] must update for the gate's [minBuild].
  static bool isBelow(int? own, int? minBuild) =>
      own != null &&
      own > 0 &&
      minBuild != null &&
      minBuild > 0 &&
      own < minBuild;

  static Future<int?> ownBuild() async {
    if (debugOwnBuild != null) return debugOwnBuild;
    if (_ownBuild != null) return _ownBuild;
    try {
      final info = await PackageInfo.fromPlatform();
      _ownBuild = int.tryParse(info.buildNumber);
    } catch (e) {
      logger.w('App build not read (${e.runtimeType})');
    }
    return _ownBuild;
  }

  /// Asks the gate and updates [required]. Returns the new value.
  static Future<bool> check({Dio? dio}) async {
    await Language.loadServerCodes();
    try {
      final own = await ownBuild();
      final client = dio ??
          Dio(BaseOptions(
              baseUrl: Apis.astraBaseUrl,
              connectTimeout: const Duration(seconds: 6),
              receiveTimeout: const Duration(seconds: 6)));
      final r = await client.get(CoreAuth.configPath, queryParameters: {
        'app': CoreAuth.app,
        'device': await CoreAuth.deviceId(),
      });
      final data = r.data is String ? jsonDecode(r.data) : r.data;
      if (data is Map) {
        // Phase R1: the languages Settings offers (kept if absent or bad).
        await Language.applyServerCodes(data['app_languages']);
        final min = data['min_build'];
        final url = data['update_url'];
        if (url is String && url.startsWith('https://')) updateUrl = url;
        required.value = isBelow(own, min is int ? min : null);
      }
    } catch (e) {
      logger.w('Update check failed (${e.runtimeType})');
    }
    return required.value;
  }

  /// For tests.
  @visibleForTesting
  static void reset() {
    required.value = false;
    updateUrl = defaultUpdateUrl;
    _ownBuild = null;
    debugOwnBuild = null;
  }
}
