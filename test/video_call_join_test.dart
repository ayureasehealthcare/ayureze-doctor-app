import 'package:doctro/model/doctor_profile.dart';
import 'package:doctro/screens/videoCall/agora_join.dart';
import 'package:doctro/screens/videoCall/model/doctorAgoraTokenGenerateModel.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AgoraJoin.choose', () {
    test('uses the own uid-bound pass when both uid and token_uid are sent',
        () {
      final j = AgoraJoin.choose(token: 'shared', uid: 25, tokenUid: 'own');
      expect((j.token, j.uid), ('own', 25));
    });

    test('falls back to the shared token with uid 0 (old servers)', () {
      for (final j in [
        AgoraJoin.choose(token: 'shared'),
        AgoraJoin.choose(token: 'shared', uid: 25),
        AgoraJoin.choose(token: 'shared', uid: 25, tokenUid: ''),
        AgoraJoin.choose(token: 'shared', tokenUid: 'own'),
        AgoraJoin.choose(token: 'shared', uid: 0, tokenUid: 'own'),
        AgoraJoin.choose(token: 'shared', uid: 4294967296, tokenUid: 'own'),
        AgoraJoin.choose(token: 'shared', uid: 'x', tokenUid: 'own'),
      ]) {
        expect((j.token, j.uid), ('shared', 0));
      }
    });

    test('reads uids sent as text or whole numbers', () {
      expect(AgoraJoin.choose(uid: '7', tokenUid: 't').uid, 7);
      expect(AgoraJoin.choose(uid: 7.0, tokenUid: 't').uid, 7);
      expect(AgoraJoin.choose(uid: 7.5, tokenUid: 't').uid, 0);
    });
  });

  test('a doctor-started call joins with the doctor\'s own pass', () {
    final m = VideoCallModel.fromJson({
      'success': true,
      'data': {'token': '', 'cn': 'c1', 'uid': 25, 'token_uid': 'own-25'},
    });
    final j = AgoraJoin.choose(
        token: m.data!.token, uid: m.data!.uid, tokenUid: m.data!.tokenUid);
    expect((j.token, j.uid), ('own-25', 25));
    final old = VideoCallModel.fromJson({
      'success': true,
      'data': {'token': 'shared', 'cn': 'c1'},
    });
    final k = AgoraJoin.choose(
        token: old.data!.token,
        uid: old.data!.uid,
        tokenUid: old.data!.tokenUid);
    expect((k.token, k.uid), ('shared', 0));
  });

  test('an incoming call joins with the profile\'s own pass', () {
    final p = DoctorProfile.fromJson({
      'success': true,
      'data': {
        'id': 8,
        'agora_token': 'shared',
        'channel_name': 'c1',
        'uid': 25,
        'token_uid': 'own-25',
      },
    });
    final j = AgoraJoin.choose(
        token: p.data!.agoraToken,
        uid: p.data!.uid,
        tokenUid: p.data!.tokenUid);
    expect((j.token, j.uid), ('own-25', 25));
    expect(p.data!.toJson()['token_uid'], 'own-25');
  });
}
