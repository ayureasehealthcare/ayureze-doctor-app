/// What the call screen joins the Agora channel with.
///
/// ayureze-core gives each person their own pass: `uid` (their users.id) and
/// `token_uid`, a token that joins only as that uid, so a leaked one can't be
/// used by anyone else. Without them (Laravel, an older core) the shared
/// `token` is used with uid 0 ("any uid"), as before.
class AgoraJoin {
  final String token;
  final int uid;

  const AgoraJoin(this.token, this.uid);

  /// Agora uids are unsigned 32-bit; 0 means "any uid".
  static const int maxUid = 0xFFFFFFFF;

  /// The person's own pass when the server sent a usable one, else the
  /// shared [token] with uid 0.
  static AgoraJoin choose({String? token, Object? uid, String? tokenUid}) {
    final own = parseUid(uid);
    if (own != null && tokenUid != null && tokenUid.isNotEmpty) {
      return AgoraJoin(tokenUid, own);
    }
    return AgoraJoin(token ?? '', 0);
  }

  /// A positive uint32 uid from JSON (int, whole number or digits), else null.
  static int? parseUid(Object? v) {
    int? n;
    if (v is int) {
      n = v;
    } else if (v is num && v == v.truncateToDouble()) {
      n = v.toInt();
    } else if (v is String) {
      n = int.tryParse(v.trim());
    }
    return n != null && n > 0 && n <= maxUid ? n : null;
  }

  bool get hasToken => token.isNotEmpty;
}
