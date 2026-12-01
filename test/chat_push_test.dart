import 'dart:convert';

import 'package:doctro/chat/providers/chat_push.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// A chat push goes through astra-notify with the user's Firebase ID token:
// only the peer and the message type leave the app (never the text, never a
// server key), and a failure never reaches the chat.
void main() {
  test('posts the peer and type with the Firebase ID token', () async {
    late http.Request seen;
    final push = ChatPush(
      client: MockClient((r) async {
        seen = r;
        return http.Response('{"pushed": true}', 200);
      }),
      idToken: () async => 'id-token-1',
    );
    expect(await push.send('doctor-uid', 1), isTrue);
    expect(seen.method, 'POST');
    expect(seen.url.toString(),
        'https://astra.ayureze.in/api/v1/notify/chat/push');
    expect(seen.headers['Authorization'], 'Bearer id-token-1');
    expect(jsonDecode(seen.body), {'peer': 'doctor-uid', 'type': 1});
  });

  test('signed out or no peer: nothing is sent', () async {
    var calls = 0;
    final client = MockClient((r) async {
      calls++;
      return http.Response('{"pushed": true}', 200);
    });
    expect(
        await ChatPush(client: client, idToken: () async => null).send('p', 0),
        isFalse);
    expect(await ChatPush(client: client, idToken: () async => 't').send('', 0),
        isFalse);
    expect(calls, 0);
  });

  test('server refusals and network errors are swallowed', () async {
    for (final client in [
      MockClient((r) async => http.Response('{"detail": "off"}', 503)),
      MockClient((r) async =>
          http.Response('{"pushed": false, "reason": "too_soon"}', 200)),
      MockClient((r) async => http.Response('not json', 200)),
      MockClient((r) async => throw http.ClientException('offline')),
    ]) {
      expect(
          await ChatPush(client: client, idToken: () async => 't').send('p', 0),
          isFalse);
    }
    expect(
        await ChatPush(
            client: MockClient((r) async => http.Response('', 200)),
            idToken: () async => throw StateError('no auth')).send('p', 0),
        isFalse);
  });
}
