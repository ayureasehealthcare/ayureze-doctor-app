import 'package:dio/dio.dart';

import 'copilot_service.dart';
import 'core_flags.dart';

/// One choice on the gate's fixed lists (a focus area or a language), with
/// its English and Tamil names.
class RoutingChoice {
  final String key;
  final String en;
  final String ta;
  const RoutingChoice(this.key, this.en, this.ta);

  static List<RoutingChoice> listFrom(Object? data) => [
        for (final x in (data is List ? data : const []))
          if (x is Map && x['key'] is String)
            RoutingChoice(x['key'] as String, '${x['en'] ?? x['key']}', '${x['ta'] ?? ''}')
      ];
}

/// The doctor's own focus areas and consult languages, and the lists to
/// pick them from (the focus-area list waits for the medical director's
/// sign-off: [signOff]).
class RoutingProfile {
  final List<String> focusAreas;
  final List<String> languages;
  final List<RoutingChoice> focusChoices;
  final List<RoutingChoice> languageChoices;
  final int maxFocus;
  final String signOff;

  const RoutingProfile(
      {this.focusAreas = const [],
      this.languages = const [],
      this.focusChoices = const [],
      this.languageChoices = const [],
      this.maxFocus = 5,
      this.signOff = ''});

  static RoutingProfile fromJson(Object? data) {
    final m = data is Map ? data : const {};
    final p = m['profile'] is Map ? m['profile'] as Map : const {};
    final c = m['config'] is Map ? m['config'] as Map : const {};
    List<String> strings(Object? v) => [for (final x in (v is List ? v : const [])) if (x is String) x];
    return RoutingProfile(
      focusAreas: strings(p['focus_areas']),
      languages: strings(p['languages']),
      focusChoices: RoutingChoice.listFrom(c['focus_areas']),
      languageChoices: RoutingChoice.listFrom(c['languages']),
      maxFocus: c['max_focus'] is int ? c['max_focus'] as int : 5,
      signOff: '${c['sign_off'] ?? ''}',
    );
  }
}

class RoutingProfileException implements Exception {
  final int? status;
  final String message;
  const RoutingProfileException(this.status, this.message);
  @override
  String toString() => message;
}

/// Phase C2 (`/api/v1/doctor/routing-profile` at the gate): the gate finds
/// the doctor's own profile from the sign-in, never from what is sent, and
/// takes only keys on its fixed lists. Behind the remote flag
/// [CoreFlags.doctorSuggestion] (off unless the gate says on).
class RoutingProfileService {
  static const path = 'api/v1/doctor/routing-profile';
  final Dio _dio;
  final Future<String?> Function() _token;

  RoutingProfileService({Dio? dio, Future<String?> Function()? token})
      : _dio = dio ?? Dio(copilotOptions(receive: const Duration(seconds: 20))),
        _token = token ?? CopilotService.doctorToken;

  static bool get enabled => CoreFlags.isFeatureOn(CoreFlags.doctorSuggestion);

  Future<RoutingProfile> _send(String method, [Object? data]) async {
    final token = await _token();
    if (token == null || token.isEmpty) {
      throw const RoutingProfileException(401, 'Please sign in again.');
    }
    try {
      final r = await _dio.request(path,
          data: data, options: Options(method: method, headers: {'Authorization': 'Bearer $token'}));
      return RoutingProfile.fromJson(r.data);
    } on DioException catch (e) {
      final detail = e.response?.data is Map ? (e.response!.data as Map)['detail'] : null;
      throw RoutingProfileException(e.response?.statusCode,
          detail is String && detail.isNotEmpty ? detail : "Couldn't reach AyurEze. Try again.");
    }
  }

  Future<RoutingProfile> load() => _send('GET');

  /// Saves the doctor's own choices (only the keys; the gate checks them).
  Future<RoutingProfile> save(List<String> focusAreas, List<String> languages) =>
      _send('PUT', {'focus_areas': focusAreas, 'languages': languages});
}
