import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The permissions the app is allowed to ship. A release build's merged
/// manifest (build/app/intermediates/merged_manifests/release/...) is
/// checked when present; the app's own manifest always.
const allowed = {
  // Network, calls (Agora), notifications (Firebase, OneSignal), payments.
  'android.permission.INTERNET',
  'android.permission.ACCESS_NETWORK_STATE',
  'android.permission.ACCESS_WIFI_STATE',
  'android.permission.CAMERA',
  'android.permission.RECORD_AUDIO',
  'android.permission.MODIFY_AUDIO_SETTINGS',
  'android.permission.BLUETOOTH',
  'android.permission.BLUETOOTH_CONNECT',
  'android.permission.FOREGROUND_SERVICE',
  'android.permission.WAKE_LOCK',
  'android.permission.VIBRATE',
  'android.permission.RECEIVE_BOOT_COMPLETED',
  'android.permission.POST_NOTIFICATIONS',
  'android.permission.READ_EXTERNAL_STORAGE',
  'android.permission.READ_BASIC_PHONE_STATE',
  'android.permission.NFC',
  'com.google.android.c2dm.permission.RECEIVE',
  'com.google.android.providers.gsf.permission.READ_GSERVICES',
  'com.ayureze.ayureze.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION',
  'com.ayureze.ayureze.permission.C2D_MESSAGE',
};

const removed = [
  'android.permission.WRITE_SETTINGS',
  'android.permission.READ_PHONE_STATE',
  'com.google.android.gms.permission.AD_ID',
  'android.permission.ACCESS_ADSERVICES_AD_ID',
  'android.permission.ACCESS_ADSERVICES_ATTRIBUTION',
  'android.permission.READ_APP_BADGE',
];

Set<String> _permissions(String xml) => {
      for (final m in RegExp(
              r'<uses-permission(?:-sdk-23)?\b[^>]*?android:name="([^"]+)"([^>]*)>')
          .allMatches(xml))
        if (!m[0]!.contains('tools:node="remove"')) m[1]!,
    };

void main() {
  test('the app manifest removes the unneeded SDK permissions', () {
    final xml =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    for (final p in removed) {
      expect(xml, contains('android:name="$p" tools:node="remove"'), reason: p);
    }
    expect(_permissions(xml).difference(allowed), isEmpty);
  });

  test('the merged release manifest holds only allowed permissions', () {
    final f = File('build/app/intermediates/merged_manifests/release/'
        'processReleaseManifest/AndroidManifest.xml');
    if (!f.existsSync()) {
      markTestSkipped('no release build here');
      return;
    }
    final got = _permissions(f.readAsStringSync());
    expect(got.difference(allowed), isEmpty);
    for (final p in removed) {
      expect(got, isNot(contains(p)));
    }
  });
}
