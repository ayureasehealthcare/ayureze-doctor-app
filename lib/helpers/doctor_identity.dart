import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/model/doctor_profile.dart';

/// The doctor id (the doctors table's id, e.g. 27) from a doctor_profile
/// reply. Its `user_id` (e.g. 79) is the login account, not the doctor.
String? doctorIdFromProfile(DoctorProfile? profile) {
  final id = profile?.data?.id;
  return id != null && id > 0 ? '$id' : null;
}

/// Saves the account's user id from a sign-up, login or OTP reply. Those
/// replies carry the *user* id (users.id), never the doctor id, so it goes
/// in [Preferences.userId]; a doctor id equal to it is dropped (older
/// versions saved the user id as the doctor id).
Future<void> saveAccountUserId(int? userId) async {
  if (userId == null || userId <= 0) return;
  await SharedPreferenceHelper.setString(Preferences.userId, '$userId');
  if (SharedPreferenceHelper.getString(Preferences.doctorId).trim() ==
      '$userId') {
    await SharedPreferenceHelper.remove(Preferences.doctorId);
  }
}

/// Reads the doctor id from doctor_profile and saves it. Returns the saved
/// id, or null when the profile couldn't be read (the stored id is then
/// left as it is, unless it is the account's user id).
Future<String?> refreshDoctorIdFromProfile(
    Future<DoctorProfile> Function() fetchProfile) async {
  try {
    final id = doctorIdFromProfile(await fetchProfile());
    if (id != null) {
      await SharedPreferenceHelper.setString(Preferences.doctorId, id);
      return id;
    }
  } catch (_) {
    // Offline or signed out: keep what is stored.
  }
  return null;
}
