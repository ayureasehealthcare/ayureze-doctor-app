import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constant/prefConstatnt.dart';
import '../constant/preferences.dart';
import '../helpers/logger.dart';
import '../retrofit/apis.dart';

typedef CoreFlagsFetcher = Future<Object?> Function();

/// The gate's switches for moving off the Laravel server
/// (`GET {astra}/api/v1/swastu/flags`; docs/backend/LARAVEL_MIGRATION.md in
/// the patient repository). Only the backend switches are read here. All are
/// off unless the gate says on: no answer, an old answer (over 3 days) or an
/// error means Laravel, as before.
abstract class CoreFlags {
  static const master = 'core_api_enabled';
  static const catalog = 'core_catalog_enabled';
  static const profile = 'core_profile_enabled';
  static const bookings = 'core_bookings_enabled';
  static const video = 'core_video_enabled';
  static const prescriptions = 'core_prescriptions_enabled';
  static const money = 'core_money_enabled';

  /// G6 sign-in through Firebase only (services/core_auth.dart).
  static const auth = 'core_auth_enabled';

  /// Phase J: the doctor co-pilot loop (Swastu's summary as an AI draft the
  /// doctor approves; services/swastu_plan_service.dart). Not a backend
  /// switch: read with [isFeatureOn], without the master switch.
  static const copilotLoop = 'doctor_copilot_loop_enabled';

  /// Phase C2: the doctor's focus areas and consult languages, for Swastu's
  /// doctor suggestion (services/routing_profile_service.dart). A feature
  /// switch like [copilotLoop]: read with [isFeatureOn].
  static const doctorSuggestion = 'swastu_doctor_suggestion_enabled';

  /// Phase C4: doses and check-in days since the last visit, beside the
  /// pre-visit brief (services/adherence_service.dart). A feature switch:
  /// read with [isFeatureOn].
  static const adherenceView = 'doctor_adherence_view_enabled';

  /// The motion polish (theme/motion.dart, docs/MOTION.md): page, dialog,
  /// sheet and snackbar transitions, press feedback, the appointment list's
  /// first-load stagger, skeleton loading and the success checks. A feature
  /// switch: read with [isFeatureOn]. Off unless the gate says on.
  static const motionPolish = 'doctor_motion_polish_enabled';
  static const known = {
    copilotLoop,
    motionPolish,
    doctorSuggestion,
    adherenceView,
    master,
    catalog,
    profile,
    bookings,
    video,
    prescriptions,
    money,
    auth
  };

  static const _kCache = 'core_flags_cache';
  static const _kCachedAt = 'core_flags_cached_at';
  static const cacheFor = Duration(days: 3);
  static const fetchTimeout = Duration(seconds: 4);
  static const minInterval = Duration(minutes: 5);

  static Map<String, bool> _values = const {};
  static DateTime? _at;
  static DateTime? _askedAt;

  /// Whether [name] is on now (and the master switch too).
  static bool isOn(String name, {DateTime? now}) {
    final at = _at;
    if (at == null) return false;
    final t = now ?? DateTime.now();
    if (t.isBefore(at) || t.difference(at) > cacheFor) return false;
    return _values[master] == true && _values[name] == true;
  }

  /// Whether the feature switch [name] is on now (no master switch; off
  /// without a fresh answer from the gate).
  static bool isFeatureOn(String name, {DateTime? now}) {
    final at = _at;
    if (at == null) return false;
    final t = now ?? DateTime.now();
    if (t.isBefore(at) || t.difference(at) > cacheFor) return false;
    return _values[name] == true;
  }

  @visibleForTesting
  static void setForTest(Map<String, bool> values, {DateTime? at}) {
    _values = values;
    _at = at ?? DateTime.now();
  }

  static Map<String, bool> parse(Object? json) {
    final flags = json is Map ? json['flags'] : null;
    if (flags is! Map) return const {};
    return {
      for (final e in flags.entries)
        if (known.contains('${e.key}') && e.value is bool)
          '${e.key}': e.value as bool,
    };
  }

  /// The kept answer, for app start.
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final raw = prefs.getString(_kCache);
      _values = raw == null ? const {} : parse({'flags': jsonDecode(raw)});
    } catch (_) {
      _values = const {};
    }
    _at = DateTime.tryParse(prefs.getString(_kCachedAt) ?? '');
  }

  /// Asks the gate (at most every [minInterval] unless [force]); any failure
  /// keeps what there was.
  static Future<void> refresh(
      {bool force = false, CoreFlagsFetcher? fetch, DateTime? now}) async {
    final t = now ?? DateTime.now();
    final asked = _askedAt;
    if (!force &&
        asked != null &&
        !t.isBefore(asked) &&
        t.difference(asked) < minInterval) {
      return;
    }
    try {
      final json = await (fetch ?? _fetch)().timeout(fetchTimeout);
      // No answer (e.g. not signed in yet): ask again next time.
      if (json is! Map || json['flags'] is! Map) return;
      _askedAt = t;
      _values = parse(json);
      _at = t;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kCache, jsonEncode(_values));
      await prefs.setString(_kCachedAt, t.toIso8601String());
    } catch (e) {
      logger.w('Core switches not refreshed: $e');
    }
  }

  static Future<Object?> _fetch() async {
    String? token;
    try {
      token = await FirebaseAuth.instance.currentUser?.getIdToken();
    } catch (_) {}
    if (token == null || token.isEmpty) {
      final app = SharedPreferenceHelper.getString(Preferences.auth_token);
      token = app == 'N_A' || app.isEmpty ? null : app;
    }
    if (token == null) return null;
    final res = await Dio().get('${Apis.astraBaseUrl}api/v1/swastu/flags',
        options: Options(headers: {'Authorization': 'Bearer $token'}));
    final data = res.data;
    return data is String ? jsonDecode(data) : data;
  }

  @visibleForTesting
  static void reset() {
    _values = const {};
    _at = null;
    _askedAt = null;
  }
}
