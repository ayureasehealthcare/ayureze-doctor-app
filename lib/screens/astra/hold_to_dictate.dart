/// Hold to dictate: recording starts only while a finger is really on the
/// mic (phone recording 31 Dec: after the microphone permission was given,
/// Astra started recording by itself with no finger on the button).
///
/// The permission dialog takes the finger away (Android cancels the
/// pointer, and a long press that was already accepted reports no end), so
/// when the dialog had to be shown nothing starts: the next hold records.
class HoldToDictateGate {
  bool _held = false;
  int _hold = 0;

  /// A finger is on the mic now.
  bool get held => _held;

  /// The hold now in progress (or the last one).
  int get hold => _hold;

  /// A long press on the mic began.
  void down() {
    _held = true;
    _hold++;
  }

  /// The finger came up, or the hold was cancelled (dialog, scroll).
  void release() => _held = false;

  /// True when [hold] is the hold in progress and its finger is still down.
  bool stillHeld(int hold) => _held && _hold == hold;

  /// Whether recording may start for the hold now in progress.
  /// [hasPermission] is the recorder's own check: `request: false` only
  /// looks, `request: true` may show the system dialog. Only an already
  /// given permission and the same hold still down after the check start
  /// recording; when the dialog had to be shown, the answer is false.
  Future<bool> mayStart(
      Future<bool> Function({bool request}) hasPermission) async {
    if (!_held) return false;
    final hold = _hold;
    if (!await hasPermission(request: false)) {
      // Ask now; whatever the answer, this hold does not record.
      await hasPermission(request: true);
      return false;
    }
    return stillHeld(hold);
  }
}
