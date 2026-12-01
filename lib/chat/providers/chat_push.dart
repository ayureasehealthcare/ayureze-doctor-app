import 'dart:convert';

import 'package:doctro/retrofit/apis.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

/// The signed-in user's Firebase ID token, or null when signed out.
typedef ChatPushIdToken = Future<String?> Function();

/// Asks astra-notify (Patientapp tools/astra-notify,
/// `POST api/v1/notify/chat/push`) to push the chat peer about the message
/// just written to Firestore. The server checks the Firebase sign-in and
/// that the message is really there, and pushes "New message" / "Photo"
/// with the sender's name, never the text. The app holds no FCM key.
class ChatPush {
  static const String path = 'api/v1/notify/chat/push';

  final http.Client? _client;
  final ChatPushIdToken _idToken;
  final String _baseUrl;

  ChatPush({http.Client? client, ChatPushIdToken? idToken, String? baseUrl})
      : _client = client,
        _idToken = idToken ?? _firebaseIdToken,
        _baseUrl = baseUrl ?? Apis.astraBaseUrl;

  static Future<String?> _firebaseIdToken() async =>
      FirebaseAuth.instance.currentUser?.getIdToken();

  /// True when the server says it pushed. Never throws: a missing push must
  /// never get in the way of the chat.
  Future<bool> send(String peerId, int type) async {
    if (peerId.isEmpty) return false;
    final client = _client ?? http.Client();
    try {
      final token = await _idToken();
      if (token == null || token.isEmpty) return false;
      final response = await client
          .post(
            Uri.parse('$_baseUrl$path'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'peer': peerId, 'type': type}),
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) return false;
      final body = jsonDecode(response.body);
      return body is Map && body['pushed'] == true;
    } catch (_) {
      return false;
    } finally {
      if (_client == null) client.close();
    }
  }
}
