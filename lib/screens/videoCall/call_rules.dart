import 'package:agora_rtc_engine/agora_rtc_engine.dart';

import 'agora_join.dart';

/// Plain rules for the doctor video call screen (the same as the patient
/// app), kept apart from the Agora engine so they can be tested without a
/// phone.

/// What the doctor sees about the link, beside "Connected" / "Ringing".
enum CallLink { fine, reconnecting, lost }

/// How long the patient may be away (their network dropped) before the call
/// is ended on this side. Agora itself reports a drop after about 20 s
/// without packets, so this is on top of that.
const Duration remoteDropGrace = Duration(seconds: 60);

/// How long an incoming call waits for the patient to be in the room before
/// it says the patient has left (they rang, then gave up).
const Duration incomingNoShowWait = Duration(seconds: 60);

/// Whether the other person left on purpose (End call) rather than losing
/// their connection. Only then does this side end the call at once; a drop
/// waits [remoteDropGrace] for them to come back.
bool remoteLeftOnPurpose(UserOfflineReasonType reason) =>
    reason != UserOfflineReasonType.userOfflineDropped;

/// The link state to show for Agora's own connection state.
CallLink linkFor(ConnectionStateType state) {
  switch (state) {
    case ConnectionStateType.connectionStateReconnecting:
    case ConnectionStateType.connectionStateConnecting:
      return CallLink.reconnecting;
    case ConnectionStateType.connectionStateFailed:
      return CallLink.lost;
    default:
      return CallLink.fine;
  }
}

/// Whether a failed connection is for good (the call can't carry on and the
/// screen should say so), rather than something Agora retries by itself.
bool connectionEndsCall(
        ConnectionStateType state, ConnectionChangedReasonType reason) =>
    state == ConnectionStateType.connectionStateFailed ||
    reason == ConnectionChangedReasonType.connectionChangedBannedByServer ||
    reason == ConnectionChangedReasonType.connectionChangedSameUidLogin;

/// The token to renew the call with, from a fresh answer of the server for
/// the same person, or null when it can't renew this call.
///
/// Only a person's own uid-bound pass can be renewed (ayureze-core makes a
/// fresh one on request for the channel on their row while their visit is
/// open). It must be for the same channel and the same uid the call joined
/// with: a different channel means a newer call replaced this one, and the
/// shared uid-0 token is never renewed.
String? renewalToken({
  required String? channel,
  required int uid,
  required String? freshChannel,
  required AgoraJoin fresh,
}) {
  if (uid == 0 || fresh.uid != uid || !fresh.hasToken) return null;
  if ((channel ?? '').isEmpty || channel != freshChannel) return null;
  return fresh.token;
}

/// Whether a call answer can be joined: a channel and a token.
bool canJoin(String? channel, AgoraJoin join) =>
    (channel ?? '').isNotEmpty && join.hasToken;

/// One call screen at a time. A second one (a notification tapped twice, or
/// Accept while Join is open) would join the same room with the same uid and
/// knock the first one out.
abstract class CallScreens {
  static Object? _owner;

  /// Claims the call for [owner]; false when another screen holds it.
  static bool claim(Object owner) {
    if (_owner != null && !identical(_owner, owner)) return false;
    _owner = owner;
    return true;
  }

  /// Gives the call up, only when [owner] holds it.
  static void release(Object owner) {
    if (identical(_owner, owner)) _owner = null;
  }

  static bool get busy => _owner != null;

  /// Tests only.
  static void reset() => _owner = null;
}
