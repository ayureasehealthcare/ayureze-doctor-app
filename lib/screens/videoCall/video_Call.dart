import 'package:doctro/widgets/clay_ui.dart';
import 'package:doctro/constant/desk_strings.dart';
import 'dart:async';
import 'dart:developer';
import 'package:doctro/widgets/app_icon.dart';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:doctro/VideoCall/overlay_handler.dart';
import 'package:doctro/VideoCall/overlay_service.dart';
import 'package:doctro/constant/app_string.dart';
import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/model/doctor_profile.dart';
import 'package:doctro/model/setting.dart';
import 'package:doctro/model/video_call_history_add_model.dart';
import 'package:doctro/retrofit/api_header.dart';
import 'package:doctro/retrofit/base_model.dart';
import 'package:doctro/retrofit/network_api.dart';
import 'package:doctro/retrofit/server_error.dart';
import 'package:doctro/screens/home page/login_home.dart';
import 'package:doctro/screens/videoCall/agora_join.dart';
import 'package:doctro/screens/videoCall/call_rules.dart';
import 'package:doctro/screens/videoCall/model/doctorAgoraTokenGenerateModel.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/widgets/osler_toast.dart';
import 'package:flutter/material.dart';
import 'package:doctro/theme/lively.dart';
import 'package:doctro/theme/app_look.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:pip_view/pip_view.dart';
import 'package:progress_indicators/progress_indicators.dart';
import 'package:provider/provider.dart';

import '../../helpers/logger.dart';

class VideoCall extends StatefulWidget {
  final bool callEnd;
  final int? id;
  final String? flag;

  VideoCall({
    required this.callEnd,
    this.id,
    this.flag,
  });
  @override
  _VideoCallState createState() => _VideoCallState();
}

class _VideoCallState extends State<VideoCall> with WidgetsBindingObserver {
  int? _remoteUid;
  bool _localUserJoined = false;
  bool muted = false;
  bool mutedVideo = false;
  // Null until initAgora() succeeds; never created for a declined call.
  RtcEngine? _engine;
  // Set once this screen is leaving, so we pop it only once.
  bool _closing = false;
  bool _historyRecorded = false;
  String? appId;
  int uid = 0;
  String? token;
  String? channelName;
  int? doctorId = 0;
  ChannelMediaOptions options = const ChannelMediaOptions(
    clientRoleType: ClientRoleType.clientRoleBroadcaster,
    channelProfile: ChannelProfileType.channelProfileCommunication,
  );

  int? callDuration = 0;
  String? callTime = "";
  String? callDate = "";

  /// A declined call (notification "Decline" action) opens this screen with
  /// callEnd / flag "Cut". It must never set up Agora or join the channel.
  bool get _isDeclined => widget.callEnd || widget.flag == "Cut";

  /// The link as Agora reports it (reconnecting after a network loss).
  CallLink _link = CallLink.fine;

  /// The patient's connection dropped; waiting [remoteDropGrace] for them.
  bool _remoteAway = false;
  Timer? _remoteAwayTimer;

  /// An incoming call whose patient never showed up.
  Timer? _noShowTimer;

  /// The camera was turned off because the app went to the background.
  bool _pausedCamera = false;
  bool _renewing = false;

  @override
  void initState() {
    log("Call End : ${widget.callEnd}\tID : ${widget.id}\tFlag : ${widget.flag}");
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    offset = const Offset(20.0, 50.0);
    if (_isDeclined) {
      _declineCall();
    } else if (!CallScreens.claim(this)) {
      // Another call screen is already open (a notification tapped twice):
      // joining again with the same uid would knock that one out.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        OslerToast.info(context,
            tr(context, 'vc_already_open', 'A video call is already open.'));
        _leaveScreen();
      });
    } else {
      settingRequest();
    }
  }

  /// Tells the server about the declined call (a zero-length call history
  /// entry; there is no separate decline endpoint) and leaves the screen.
  Future<void> _declineCall() async {
    final now = DateTime.now();
    callTime = DateFormat('h:mm a').format(now);
    callDate = DateFormat('yyyy-MM-dd').format(now);
    callDuration = 0;
    doctorId = int.tryParse(SharedPreferenceHelper.doctorIdOrNull() ?? '');
    if (widget.id != null) {
      await callApiAddVideoCallHistory();
    }
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _leaveScreen());
  }

  /// Pops this call screen once. When it is the only route (it replaced
  /// the previous screen), go to the home screen instead of a black screen.
  void _leaveScreen() {
    if (!mounted || _closing) return;
    _closing = true;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacement(
          MaterialPageRoute(builder: (context) => LoginHomeScreen(chat: "")));
    }
  }

  /// Records the call once; only when the patient actually joined.
  void _recordHistoryOnce() {
    if (_historyRecorded || callTime == "" || callDate == "") return;
    _historyRecorded = true;
    callApiAddVideoCallHistory();
  }

  void _showSetupError(String message) {
    if (!mounted) return;
    OslerToast.error(context, message);
    _leaveScreen();
  }

  Offset offset = Offset.zero;
  int? boxNumberIsDragged;

  Widget _toolbar() {
    return Consumer<OverlayHandlerProvider>(
      builder: (context, overlayProvider, _) {
        return Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            margin: const EdgeInsets.only(bottom: 30),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: AyurezeTheme.surfaceDark.withOpacity(0.72),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                  color: AyurezeTheme.border.withOpacity(0.35), width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                // Mute Audio
                _buildControlButton(
                  label: muted
                      ? tr(context, 'vc_unmute', 'Unmute microphone')
                      : tr(context, 'vc_mute', 'Mute microphone'),
                  onPressed: _onToggleMute,
                  icon: muted ? AppIcons.micOff : AppIcons.mic,
                  color: muted
                      ? AyurezeTheme.remoteRed100
                      : AyurezeTheme.darkTextPrimary,
                  bgColor: muted
                      ? AyurezeTheme.surface
                      : AyurezeTheme.surface.withOpacity(0.2),
                ),
                const SizedBox(width: 15),

                // Mute Video
                _buildControlButton(
                  label: mutedVideo
                      ? tr(context, 'vc_camera_on', 'Turn camera on')
                      : tr(context, 'vc_camera_off', 'Turn camera off'),
                  onPressed: _onToggleVideo,
                  icon: mutedVideo ? AppIcons.videoCallOff : AppIcons.videoCall,
                  color: mutedVideo
                      ? AyurezeTheme.remoteRed100
                      : AyurezeTheme.darkTextPrimary,
                  bgColor: mutedVideo
                      ? AyurezeTheme.surface
                      : AyurezeTheme.surface.withOpacity(0.2),
                ),
                const SizedBox(width: 15),

                // Switch Camera
                _buildControlButton(
                  label: tr(context, 'vc_flip', 'Switch camera'),
                  onPressed: _onSwitchCamera,
                  icon: AppIcons.flipCameraIos,
                  color: AyurezeTheme.darkTextPrimary,
                  bgColor: AyurezeTheme.surface.withOpacity(0.2),
                ),
                const SizedBox(width: 25),

                // End Call
                _labelled(
                    tr(context, 'vc_end', 'End call'),
                    GestureDetector(
                      onTap: () => _onCallEnd(context),
                      child: Container(
                        height: 55,
                        width: 55,
                        decoration: const BoxDecoration(
                          color: Clay.red,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black26,
                                blurRadius: 10,
                                offset: Offset(0, 4))
                          ],
                        ),
                        child: AppIcon(AppIcons.callEnd,
                            color: Colors.white, size: 28),
                      ),
                    )),
              ],
            ),
          ),
        );
      },
    );
  }

  /// One labelled control for screen readers, with a tooltip.
  Widget _labelled(String label, Widget child) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: Tooltip(message: label, child: child),
      );

  Widget _buildControlButton({
    required String label,
    required VoidCallback onPressed,
    required IconData icon,
    required Color color,
    required Color bgColor,
  }) {
    return _labelled(
        label,
        GestureDetector(
          onTap: onPressed,
          child: Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: bgColor,
              shape: BoxShape.circle,
            ),
            child: AppIcon(icon, color: color, size: 22),
          ),
        ));
  }

  void _onToggleVideo() {
    final engine = _engine;
    if (engine == null) return;
    setState(() {
      mutedVideo = !mutedVideo;
    });
    engine.muteLocalVideoStream(mutedVideo);
  }

  void _onCallEnd(BuildContext context) {
    try {
      setState(() {
        _localUserJoined = false;
        _remoteUid = null;
      });
      _engine?.leaveChannel();
    } catch (e) {
      logger.e(e);
    }
    if (widget.flag == "OutGoing") {
      // onLeaveChannel may not fire once the screen is gone.
      _recordHistoryOnce();
    }
    _leaveScreen();
  }

  void _onToggleMute() {
    final engine = _engine;
    if (engine == null) return;
    setState(() {
      muted = !muted;
    });
    engine.muteLocalAudioStream(muted);
  }

  void _onSwitchCamera() {
    _engine?.switchCamera().catchError((Object e) => logger.e(e));
  }

  /// In the background Android stops the camera, so the patient would see
  /// a frozen picture: send "camera off" instead, and turn it back on
  /// (unless the doctor turned it off) when the app is back.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final engine = _engine;
    if (engine == null || !_localUserJoined) return;
    if (state == AppLifecycleState.paused && !mutedVideo && !_pausedCamera) {
      _pausedCamera = true;
      engine.muteLocalVideoStream(true).catchError((Object e) => logger.e(e));
    } else if (state == AppLifecycleState.resumed && _pausedCamera) {
      _pausedCamera = false;
      engine
          .muteLocalVideoStream(mutedVideo)
          .catchError((Object e) => logger.e(e));
    }
  }

  /// The pass is about to run out (1 h): ask the server (doctor_profile)
  /// for a fresh one for the same room and uid. The shared uid-0 token
  /// can't be renewed.
  Future<void> _renewToken() async {
    if (_renewing || _engine == null || uid == 0 || !mounted) return;
    _renewing = true;
    try {
      final response =
          await RestClient(await RetroApi().dioData(context)).doctorProfile();
      final data = response.data;
      final fresh = data == null
          ? null
          : renewalToken(
              channel: channelName,
              uid: uid,
              freshChannel: data.channelName,
              fresh: AgoraJoin.choose(
                  token: data.agoraToken,
                  uid: data.uid,
                  tokenUid: data.tokenUid));
      final engine = _engine;
      if (fresh == null || !mounted || engine == null) return;
      token = fresh;
      await engine.renewToken(fresh);
    } catch (e) {
      logger.e("Renewing the call pass failed: $e");
    } finally {
      _renewing = false;
    }
  }

  /// Ends the call from this side with a message.
  void _endWith(String message) {
    if (!mounted || _closing) return;
    OslerToast.info(context, message);
    _onCallEnd(context);
  }

  /// The line under the avatar while the patient isn't on screen.
  String _waitingText(BuildContext context) {
    if (widget.callEnd == true) {
      return getTranslated(context, AppString.disconnect_call).toString();
    }
    if (_link == CallLink.lost) {
      return tr(context, 'vc_lost', 'Connection lost');
    }
    if (_link == CallLink.reconnecting && _localUserJoined) {
      return tr(context, 'vc_reconnecting', 'Reconnecting...');
    }
    if (_remoteAway) {
      return tr(context, 'vc_patient_away',
          'Waiting for the patient to reconnect...');
    }
    return widget.flag == "OutGoing"
        ? getTranslated(context, AppString.ringing).toString()
        : getTranslated(context, AppString.connect_call).toString();
  }

  Future<void> initAgora() async {
    if (_isDeclined || _engine != null) return;
    var statuses = await [
      Permission.camera,
      Permission.microphone,
    ].request();
    if (statuses[Permission.camera] != PermissionStatus.granted ||
        statuses[Permission.microphone] != PermissionStatus.granted) {
      _showSetupError("Camera and microphone access are needed for the call.");
      return;
    }
    if (!mounted) return;
    RtcEngine? engine;
    try {
      engine = createAgoraRtcEngine();
      await engine.initialize(RtcEngineContext(
          appId: appId != null
              ? appId
              : SharedPreferenceHelper.getString(Preferences.agoraAppId)));
      if (!mounted) {
        await engine.release();
        return;
      }
      _engine = engine;
      await engine.enableVideo();
      await engine.setVideoEncoderConfiguration(
        const VideoEncoderConfiguration(
          dimensions: VideoDimensions(width: 640, height: 360),
          frameRate: 15,
          bitrate: 0,
          orientationMode: OrientationMode.orientationModeFixedPortrait,
        ),
      );

      engine.registerEventHandler(
        RtcEngineEventHandler(
          onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
            log("Local user uid : ${connection.localUid} joined the channel");
            if (!mounted) return;
            setState(() {
              _localUserJoined = true;
            });
          },
          onUserJoined: (RtcConnection connection, int remoteUid, int elapsed) {
            log("Remote user uid:$remoteUid joined the channel");
            DateTime now = DateTime.now();
            // The call started when the patient first joined (a reconnect
            // keeps the start time, so history shows one call).
            if (callTime == "") {
              callTime = DateFormat('h:mm a').format(now);
              callDate = DateFormat('yyyy-MM-dd').format(now);
            }
            _noShowTimer?.cancel();
            _remoteAwayTimer?.cancel();
            if (!mounted) return;
            setState(() {
              _remoteUid = remoteUid;
              _remoteAway = false;
            });
          },
          onUserOffline: (RtcConnection connection, int remoteUid,
              UserOfflineReasonType reason) {
            if (!mounted) {
              _engine?.leaveChannel();
              return;
            }
            if (!remoteLeftOnPurpose(reason)) {
              // Their network dropped: keep the room open for them a while.
              setState(() {
                _remoteUid = null;
                _remoteAway = true;
              });
              _remoteAwayTimer?.cancel();
              _remoteAwayTimer = Timer(remoteDropGrace, () {
                if (mounted && _remoteAway) {
                  _endWith(tr(context, 'vc_patient_lost',
                      "The patient's connection was lost. Call ended."));
                }
              });
              return;
            }
            _engine?.leaveChannel();
            setState(() {
              _remoteUid = null;
              _remoteAway = false;
            });
            OslerToast.info(context, "Call Ended");
          },
          onConnectionStateChanged: (RtcConnection connection,
              ConnectionStateType state, ConnectionChangedReasonType reason) {
            log("Call connection: $state ($reason)");
            if (!mounted) return;
            final link = linkFor(state);
            if (link != _link) setState(() => _link = link);
            if (connectionEndsCall(state, reason)) {
              _endWith(tr(context, 'vc_connection_lost',
                  'The call connection was lost. Please call again.'));
            }
          },
          onTokenPrivilegeWillExpire: (RtcConnection connection, String _) {
            _renewToken();
          },
          onRequestToken: (RtcConnection connection) {
            _renewToken();
          },
          onLeaveChannel: (RtcConnection connection, RtcStats details) {
            callDuration = details.duration;
            if (widget.flag == "OutGoing") {
              // The patient left (or we hung up): record it and close the
              // call screen instead of leaving the doctor on a dead call.
              _recordHistoryOnce();
              if (!mounted) return;
              OverlayService().removeVideosOverlay(
                  context,
                  VideoCall(
                    id: widget.id,
                    callEnd: false,
                  ));
              _leaveScreen();
            } else {
              _recordHistoryOnce();
              if (!mounted || _closing) return;
              _closing = true;
              Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (context) => LoginHomeScreen(chat: "")));
            }
          },
        ),
      );
      if (canJoin(channelName, AgoraJoin(token ?? '', uid))) {
        await engine.startPreview();
        if (!mounted) return;
        await engine.joinChannel(
          token: '$token',
          channelId: '$channelName',
          uid: uid,
          options: options,
        );
        if (widget.flag != "OutGoing" && mounted) {
          // The patient rang, then gave up: don't wait in an empty room.
          _noShowTimer = Timer(incomingNoShowWait, () {
            if (mounted && _remoteUid == null && !_remoteAway) {
              _endWith(tr(context, 'vc_patient_left',
                  'The patient has left the call.'));
            }
          });
        }
      } else {
        // No call on the profile any more (it ended before it was opened):
        // say so instead of waiting on "Connecting" for ever.
        if (!mounted) return;
        _showSetupError(tr(context, 'vc_no_call',
            'This call has ended or could not be started.'));
      }
    } catch (e) {
      logger.e(e);
      if (_engine == null && engine != null) {
        try {
          await engine.release();
        } catch (_) {}
      }
      _showSetupError("Couldn't start the video call. Please try again.");
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    CallScreens.release(this);
    _remoteAwayTimer?.cancel();
    _noShowTimer?.cancel();
    final engine = _engine;
    _engine = null;
    if (engine != null) {
      // Leave and release before the State goes away; not awaited because
      // dispose() must be synchronous.
      engine.leaveChannel().catchError((_) {}).whenComplete(() {
        engine.release().catchError((_) {});
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isDeclined) {
      // Only shown for the moment it takes to report the decline and leave.
      return Scaffold(
        backgroundColor: AppLook.adapt(const Color(0xFF1A1A1A)),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    double width = MediaQuery.of(context).size.width;
    double height = MediaQuery.of(context).size.height;

    return PIPView(
      builder: (context, isFloating) {
        return Scaffold(
          backgroundColor: AppLook.adapt(const Color(0xFF1A1A1A)),
          body: Consumer<OverlayHandlerProvider>(
            builder: (context, overlayProvider, _) {
              return Stack(
                children: [
                  // Remote Video (Background)
                  Positioned.fill(
                    child: _remoteVideo(),
                  ),

                  // Top Status Bar (Duration / Name)
                  if (_remoteUid != null)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      // Under the status bar and any notch, not a fixed 50.
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color:
                                    AyurezeTheme.surfaceDark.withOpacity(0.7),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: AyurezeTheme.remoteRed100,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    DeskStrings.of(context)(DeskStrings.vcLive),
                                    style: TextStyle(
                                        color: AyurezeTheme.darkTextPrimary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                  // Local Preview (Floating)
                  if (!widget.callEnd)
                    Positioned(
                      right: 20,
                      top: 100,
                      child: GestureDetector(
                        onPanUpdate: (details) {
                          setState(() {
                            // Boundary checks
                            double newX = offset.dx + details.delta.dx;
                            double newY = offset.dy + details.delta.dy;
                            if (newX > 0 &&
                                newX < width - 120 &&
                                newY > 0 &&
                                newY < height - 160) {
                              offset = Offset(newX, newY);
                            }
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 120,
                          height: 160,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: AyurezeTheme.border.withOpacity(0.5),
                                width: 1.5),
                            boxShadow: const [
                              BoxShadow(
                                  color: Color(0x55000000),
                                  blurRadius: 10,
                                  spreadRadius: 2)
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: _localUserJoined && !mutedVideo
                                ? _localPreview()
                                : Container(
                                    color: AyurezeTheme.surfaceDark,
                                    child: AppIcon(AppIcons.videocamOff,
                                        color: AyurezeTheme.textMuted,
                                        size: 30),
                                  ),
                          ),
                        ),
                      ),
                    ),

                  // Bottom Toolbar
                  _toolbar(),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Future<BaseModel<DoctorProfile>> doctorProfile() async {
    DoctorProfile response;
    try {
      response =
          await RestClient(await RetroApi().dioData(context)).doctorProfile();
      if (response.success == true) {
        // Own uid-bound pass from ayureze-core when sent, else the shared token.
        final join = AgoraJoin.choose(
            token: response.data!.agoraToken,
            uid: response.data!.uid,
            tokenUid: response.data!.tokenUid);
        token = join.token;
        uid = join.uid;
        channelName = response.data!.channelName;
        doctorId = response.data!.id;
        await initAgora();
      }
      if (mounted) setState(() {});
    } catch (error, stacktrace) {
      log("Exception occur: $error stackTrace: $stacktrace");
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  Future<void> agoraTokenGenerateDoctor() async {
    VideoCallModel response;
    Map<String, dynamic> body = {"to_id": widget.id};
    log("body  = $body");
    try {
      response = await RestClient(await RetroApi().dioData(context))
          .generateDoctorAgoraTokenCall(body);
      if (response.success == true) {
        channelName = response.data!.cn;
        final join = AgoraJoin.choose(
            token: response.data!.token,
            uid: response.data!.uid,
            tokenUid: response.data!.tokenUid);
        token = join.token;
        uid = join.uid;
        doctorId = int.tryParse(SharedPreferenceHelper.doctorIdOrNull() ?? '');
        await initAgora();
        if (mounted) setState(() {});
      } else {
        _showSetupError("Failed to call the patient! Unable to connect!");
      }
    } catch (error) {
      _showSetupError("Failed to call the patient! Unable to connect!");
    }
  }

  Future<BaseModel<Setting>> settingRequest() async {
    Setting response;
    try {
      response =
          await RestClient(await RetroApi().dioData(context)).settingRequest();

      appId = response.data!.agoraAppId;
      if (!mounted) return BaseModel()..data = response;
      if (widget.flag != "OutGoing") {
        await doctorProfile();
      } else {
        await agoraTokenGenerateDoctor();
      }
      if (mounted) setState(() {});
    } catch (error, stacktrace) {
      logger.e("Exception occur: $error stackTrace: $stacktrace");
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  Future<BaseModel<VideoCallHistoryAddModel>>
      callApiAddVideoCallHistory() async {
    VideoCallHistoryAddModel response;
    Map<String, dynamic> body = {
      "user_id": widget.id,
      "date": callDate,
      "start_time": callTime,
      "duration": callDuration,
      "doctor_id": doctorId,
    };
    try {
      response = await RestClient(await RetroApi().dioData(context))
          .videoCallHistoryAddRequest(body);
    } catch (error, stacktrace) {
      log("Exception occur: $error stackTrace: $stacktrace");
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  Widget _localPreview() {
    final engine = _engine;
    if (engine == null) return const SizedBox.shrink();
    return AgoraVideoView(
      controller: VideoViewController(
        rtcEngine: engine,
        canvas: const VideoCanvas(
          uid: 0,
          renderMode: RenderModeType.renderModeHidden,
        ),
      ),
    );
  }

  Widget _remoteVideo() {
    final engine = _engine;
    if (_remoteUid != null && engine != null) {
      return AgoraVideoView(
        controller: VideoViewController.remote(
          rtcEngine: engine,
          canvas: VideoCanvas(
            uid: _remoteUid,
            renderMode: RenderModeType.renderModeHidden,
          ),
          connection: RtcConnection(channelId: channelName),
        ),
      );
    } else {
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            // The AyurEze forest, not an off-palette teal.
            // Lively: an evening sky, indigo into pine.
            colors: LivelyUi.on
                ? [const Color(0xFF2A2560), const Color(0xFF0F3D2E)]
                : [Clay.green2, Clay.edge],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 50,
                backgroundColor: AyurezeTheme.surface.withOpacity(0.15),
                child: AppIcon(AppIcons.person,
                    size: 50,
                    color: LivelyUi.on
                        ? Colors.white
                        : AyurezeTheme.textSecondary),
              ),
              const SizedBox(height: 25),
              ScalingText(
                _waitingText(context),
                style: TextStyle(
                    fontSize: 18,
                    color: AyurezeTheme.darkTextPrimary,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0.5),
              ),
            ],
          ),
        ),
      );
    }
  }
}
