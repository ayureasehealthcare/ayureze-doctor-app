import 'package:doctro/constant/copilot_strings.dart';
import 'package:doctro/theme/motion.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/constant/screen_strings.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:doctro/theme/lively.dart';
import 'package:doctro/theme/lively_inputs.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:doctro/services/astra_api_service.dart';
import 'package:doctro/screens/astra/hold_to_dictate.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/model/astra/ai_response_models.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';

class AstraAIChatScreen extends StatefulWidget {
  const AstraAIChatScreen({Key? key}) : super(key: key);

  @override
  _AstraAIChatScreenState createState() => _AstraAIChatScreenState();
}

class _AstraAIChatScreenState extends State<AstraAIChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final AstraApiService _apiService = AstraApiService();
  final List<ChatMessage> _messages = [];

  // Voice Recording state
  final AudioRecorder _audioRecorder = AudioRecorder();
  bool _isRecording = false;
  String? _recordingPath;

  /// Hold to dictate: recording only while the finger is on the mic.
  final HoldToDictateGate _hold = HoldToDictateGate();
  bool _starting = false;

  // Lively (flag doctor_lively_ui_enabled): the microphone level for the
  // composer's live ring, and a hold slid left to cancel.
  final ValueNotifier<double> _level = ValueNotifier(0);
  StreamSubscription<Amplitude>? _amplitude;
  bool _cancelArmed = false;

  bool _isLoading = false;
  bool _isBrainOnline = true;
  bool _greeted = false;

  String _t(String key) => ScreenStrings.of(context)(key);

  @override
  void initState() {
    super.initState();
    _refreshBrainStatus();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The greeting needs the app language, which initState can't read.
    if (!_greeted) {
      _greeted = true;
      _addInitialMessage();
    }
  }

  Future<void> _refreshBrainStatus() async {
    try {
      final health = await _apiService.checkBrainHealth();
      final engine = health['engine_api'];
      final bool engineOnline = engine is Map && engine['status'] == 'online';
      if (!mounted) return;
      setState(() {
        _isBrainOnline = engineOnline;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isBrainOnline = false;
      });
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _amplitude?.cancel();
    _level.dispose();
    _audioRecorder.dispose();
    super.dispose();
  }

  String? _sessionId;

  /// Called before the first build, so no setState.
  void _addInitialMessage() {
    _messages.add(ChatMessage(
      text: _t(ScreenStrings.axHello),
      isMe: false,
      time: DateTime.now(),
    ));
  }

  Future<void> _sendMessage({String? voicePath}) async {
    String message = _messageController.text.trim();
    if (message.isEmpty && voicePath == null) return;

    setState(() {
      if (message.isNotEmpty) {
        _messages.add(ChatMessage(
          text: message,
          isMe: true,
          time: DateTime.now(),
        ));
        _messageController.clear();
      }
      _isLoading = true;
    });

    _scrollToBottom();

    try {
      final user = FirebaseAuth.instance.currentUser;
      final String uniqueId =
          SharedPreferenceHelper.getString(Preferences.uniqueId);
      // "0" / "N_A" / empty are placeholders, never a real doctor id.
      final String? fallbackUserId =
          SharedPreferenceHelper.isUsableDoctorId(uniqueId)
              ? uniqueId.trim()
              : SharedPreferenceHelper.doctorIdOrNull();
      final String effectiveUserId =
          user?.uid ?? fallbackUserId ?? 'doctor_app_user';

      // Prepare history for memory (last 10 messages)
      List<Map<String, String>> history = _messages
          .where((m) => !m.isSystem && !m.isError)
          .toList()
          .reversed
          .skip(
              1) // Skip the message we just added (or the voice processing message)
          .take(10)
          .toList()
          .reversed
          .map((m) => <String, String>{
                'role': m.isMe ? 'user' : 'assistant',
                'content': m.text,
              })
          .toList();

      Map<String, dynamic> response;

      if (voicePath != null) {
        // Handle voice processing
        if (mounted) {
          setState(() {
            _messages.add(ChatMessage(
              text: _t(ScreenStrings.axProcessingVoice),
              isMe: true,
              time: DateTime.now(),
              isSystem: true,
            ));
          });
        }

        final voiceResponse =
            await _apiService.processVoice(File(voicePath), effectiveUserId);
        final String extractedText =
            (voiceResponse['text'] ?? '').toString().trim();
        // Nothing was heard: say so rather than send a placeholder.
        if (extractedText.isEmpty) {
          if (mounted) {
            setState(() {
              _messages.add(ChatMessage(
                text: _t(ScreenStrings.axNoHear),
                isMe: false,
                time: DateTime.now(),
                isSystem: true,
              ));
              _isLoading = false;
            });
            _scrollToBottom();
          }
          return;
        }

        response = await _apiService.brainChat({
          'q': extractedText,
          'user_id': effectiveUserId,
          'session_id': _sessionId,
          'history': history,
          'user_metadata': {
            'role': 'doctor',
            'source': 'voice',
            'precise': true // Request precise clinical response
          }
        });
      } else {
        // Regular text chat
        response = await _apiService.brainChat({
          'q': message,
          'user_id': effectiveUserId,
          'session_id': _sessionId,
          'history': history,
          'user_metadata': {
            'role': 'doctor',
            'precise': true // Request precise clinical response
          }
        });
      }

      final aiResponse = AIChatResponse.fromJson(response);

      // Store session ID for memory
      if (aiResponse.sessionId != null) {
        _sessionId = aiResponse.sessionId;
      }

      if (mounted) {
        setState(() {
          _messages.add(ChatMessage(
            text: aiResponse.response ?? _t(ScreenStrings.axNoReply),
            isMe: false,
            time: DateTime.now(),
            isAiReply: aiResponse.response != null,
          ));
          _isLoading = false;
        });
      }
    } catch (e) {
      final String errorText = e.toString();
      // Improved error reporting
      if (!mounted) return;
      // A plain message: the raw exception is not for the doctor.
      String friendlyMessage = _t(ScreenStrings.axFailed);

      if (errorText.contains('401') || errorText.contains('Unauthorized')) {
        friendlyMessage = _t(ScreenStrings.axSession);
      } else if (errorText.contains('500') || errorText.contains('Server')) {
        friendlyMessage = _t(ScreenStrings.axServer);
      } else if (errorText.contains('Timeout')) {
        friendlyMessage = _t(ScreenStrings.axSlow);
      }

      if (mounted) {
        setState(() {
          _messages.add(ChatMessage(
            text: friendlyMessage,
            isMe: false,
            time: DateTime.now(),
            isError: true,
          ));
          _isLoading = false;
        });
      }
    }

    _scrollToBottom();
  }

  /// A long press on the mic began: record while it is held.
  void _holdStart() {
    _hold.down();
    _startRecording();
  }

  /// The finger came up: send what was recorded (or drop it when slid
  /// left to cancel).
  void _holdEnd({bool cancel = false}) {
    _hold.release();
    cancel ? _cancelRecording() : _stopRecording();
  }

  /// The hold was taken away (the permission dialog, the system): nothing
  /// keeps recording and nothing is sent.
  void _holdCancelled() {
    if (!_hold.held) return;
    _hold.release();
    _cancelRecording(quietly: true);
  }

  Future<void> _startRecording() async {
    if (_isRecording || _starting) return;
    _starting = true;
    try {
      final hold = _hold.hold;
      if (await _hold.mayStart(_audioRecorder.hasPermission) && mounted) {
        final directory = await getTemporaryDirectory();
        if (!_hold.stillHeld(hold) || !mounted) return;
        _recordingPath =
            '${directory.path}/astra_voice_${DateTime.now().millisecondsSinceEpoch}.wav';

        await _audioRecorder.start(const RecordConfig(), path: _recordingPath!);
        // Let go while the recorder was starting: drop it, send nothing.
        if (!_hold.stillHeld(hold) || !mounted) {
          try {
            await _audioRecorder.cancel();
          } catch (_) {}
          return;
        }
        setState(() {
          _isRecording = true;
          _cancelArmed = false;
        });
        if (LivelyUi.on) {
          _amplitude?.cancel();
          _amplitude = _audioRecorder
              .onAmplitudeChanged(const Duration(milliseconds: 120))
              .listen((a) =>
                  _level.value = ((a.current + 45) / 40).clamp(0.0, 1.0));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showPolishedSnackBar(
          SnackBar(
              content: Text(CopilotStrings.fill(
                  _t(ScreenStrings.axRecordError), {'error': e}))),
        );
      }
    } finally {
      _starting = false;
    }
  }

  void _quiet() {
    _amplitude?.cancel();
    _amplitude = null;
    _level.value = 0;
  }

  /// Lively: a hold slid left drops the recording; nothing is sent.
  Future<void> _cancelRecording({bool quietly = false}) async {
    _quiet();
    if (!_isRecording) return;
    try {
      await _audioRecorder.cancel();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _isRecording = false;
      _cancelArmed = false;
    });
    if (quietly) return;
    ScaffoldMessenger.of(context).showPolishedSnackBar(SnackBar(
        content: Text(tr(context, 'lively_recording_cancelled',
            'Recording cancelled'))));
  }

  Future<void> _stopRecording() async {
    _quiet();
    try {
      if (!_isRecording) return;
      final path = await _audioRecorder.stop();
      setState(() {
        _isRecording = false;
        _recordingPath = path;
      });
      if (path != null) {
        _sendMessage(voicePath: path);
      }
    } catch (e) {
      setState(() => _isRecording = false);
      ScaffoldMessenger.of(context).showPolishedSnackBar(
        SnackBar(
            content: Text(CopilotStrings.fill(
                _t(ScreenStrings.axRecordError), {'error': e}))),
      );
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final lively = LivelyUi.on;
    return Scaffold(
      // Lively: the cream page with the day sky behind the chat.
      backgroundColor: lively ? Lively.cream : null,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: lively ? LivelyBlock.yellow.fill : null,
        shape: lively
            ? const RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.vertical(bottom: Radius.circular(24)))
            : null,
        title: Row(
          children: [
            const IconTile(AppIcons.psychology, size: 36, iconSize: 20),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_t(ScreenStrings.axTitle),
                    style: TextStyle(
                        color: AyurezeTheme.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _isBrainOnline
                            ? AyurezeTheme.clayGreen
                            : AyurezeTheme.warning,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                        _t(_isBrainOnline
                            ? ScreenStrings.axActive
                            : ScreenStrings.axOffline),
                        style: TextStyle(
                            color: AyurezeTheme.textSecondary, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ],
        ),
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: AppIcon(AppIcons.arrowBackIosNew,
              color: AyurezeTheme.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _scene(Column(
        children: [
          // Always on screen: Astra's replies are drafts for the doctor.
          Semantics(
            container: true,
            label: _t(ScreenStrings.axDraftBanner),
            excludeSemantics: true,
            child: Container(
              key: const ValueKey('astra-draft-banner'),
              width: double.infinity,
              // Lively: a rounded block of its own, larger words.
              margin: lively
                  ? const EdgeInsets.fromLTRB(16, 10, 16, 0)
                  : EdgeInsets.zero,
              decoration: lively
                  ? BoxDecoration(
                      color: LivelyBlock.yellow.fill,
                      borderRadius: BorderRadius.circular(Lively.radiusTile),
                      border:
                          Border.all(color: LivelyBlock.yellow.ink, width: 1.5),
                    )
                  : null,
              padding: EdgeInsets.symmetric(
                  horizontal: lively ? 16 : 20, vertical: lively ? 12 : 10),
              // Lively: a solid yellow block, so the label never sits
              // on the sky.
              color:
                  lively ? null : AyurezeTheme.warning.withValues(alpha: 0.12),
              child: Row(
                children: [
                  AppIcon(AppIcons.info,
                      color: lively
                          ? LivelyBlock.yellow.ink
                          : AyurezeTheme.textPrimary,
                      size: lively ? 22 : 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _t(ScreenStrings.axDraftBanner),
                      style: TextStyle(
                          color: lively
                              ? LivelyBlock.yellow.ink
                              : AyurezeTheme.textPrimary,
                          fontSize: lively ? 15 : 13,
                          fontWeight:
                              lively ? FontWeight.w800 : FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(20),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                return _buildMessageBubble(_messages[index]);
              },
            ),
          ),
          if (_isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                children: [
                  SizedBox(
                      height: 15,
                      width: 15,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AyurezeTheme.forestDeep)),
                  const SizedBox(width: 10),
                  Text(_t(ScreenStrings.axThinking),
                      style: TextStyle(
                          color: AyurezeTheme.textSecondary, fontSize: 12)),
                ],
              ),
            ),
          _buildInputArea(),
        ],
      )),
    );
  }

  /// Lively: the day sky behind the conversation; otherwise as it was.
  Widget _scene(Widget child) =>
      LivelyUi.on ? LivelyBackdrop(header: 240, child: child) : child;

  Widget _buildMessageBubble(ChatMessage message) {
    return Align(
      alignment: message.isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 15),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          // Lively: the doctor's words on pine, Astra's on white cards,
          // notes on mint.
          color: message.isError
              ? AyurezeTheme.danger.withOpacity(0.1)
              : (message.isSystem
                  ? (LivelyUi.on
                      ? LivelyBlock.mint.fill
                      : AyurezeTheme.lightGreenSoft)
                  : (message.isMe
                      ? (LivelyUi.on ? Lively.pine : AyurezeTheme.forestDeep)
                      : (LivelyUi.on ? Lively.card : AyurezeTheme.surface))),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(message.isMe ? 20 : 0),
            bottomRight: Radius.circular(message.isMe ? 0 : 20),
          ),
          boxShadow: [
            if (!message.isMe)
              BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.isAiReply)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  _t(ScreenStrings.axDraftLabel),
                  style: TextStyle(
                    color: AyurezeTheme.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            Text(
              message.text,
              style: TextStyle(
                color: message.isError
                    ? AyurezeTheme.remoteRed50
                    : (message.isSystem
                        ? (LivelyUi.on
                            ? LivelyBlock.mint.ink
                            : AyurezeTheme.forestDeep)
                        : (message.isMe
                            ? Colors.white
                            : AyurezeTheme.textPrimary)),
                fontSize: LivelyUi.on ? 15 : 14,
                height: LivelyUi.on ? 1.4 : null,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              DateFormat('hh:mm a').format(message.time),
              style: TextStyle(
                color:
                    message.isMe ? Colors.white70 : AyurezeTheme.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    // Lively: the shared Lively composer. Hold the mic to dictate (a live
    // level ring), release to send, slide left to cancel; with text the
    // mic becomes send (flag off: the bar below, as before).
    if (LivelyUi.on) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          child: LivelyComposer(
            key: const ValueKey('astra-composer-lively'),
            controller: _messageController,
            hint: _t(ScreenStrings.axHint),
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _sendMessage(),
            onSend: () => _sendMessage(),
            sendLabel: tr(context, 'a11y_send', 'Send'),
            sending: _isLoading,
            onMic: () => ScaffoldMessenger.of(context).showPolishedSnackBar(
                SnackBar(
                    content: Text(tr(context, 'lively_hold_to_dictate',
                        'Hold to dictate')))),
            micLabel: tr(context, 'lively_hold_to_dictate', 'Hold to dictate'),
            micGlyph: _isRecording ? LivelyGlyph.stop : LivelyGlyph.mic,
            micColor: _isRecording
                ? (_cancelArmed ? Lively.muted : AyurezeTheme.remoteRed50)
                : null,
            listening: _isRecording,
            level: _level,
            listeningNote: tr(context, 'lively_release_to_send',
                'Release to send · slide left to cancel'),
            onMicHoldStart: (_) => _holdStart(),
            onMicHoldCancel: _holdCancelled,
            onMicHoldMove: (d) {
              final armed = d.offsetFromOrigin.dx < -72;
              if (armed != _cancelArmed) setState(() => _cancelArmed = armed);
            },
            onMicHoldEnd: (_) => _holdEnd(cancel: _cancelArmed),
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
      decoration: BoxDecoration(
        color: LivelyUi.on ? Lively.card : AyurezeTheme.surface,
        borderRadius: LivelyUi.on
            ? const BorderRadius.vertical(top: Radius.circular(26))
            : null,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 20,
              offset: const Offset(0, -5)),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Listener(
              // A hold taken away (the permission dialog): stop, send
              // nothing.
              onPointerCancel: (_) => _holdCancelled(),
              child: GestureDetector(
              onLongPressStart: (_) => _holdStart(),
              onLongPressEnd: (_) => _holdEnd(),
              child: Container(
                // 14 + 20 + 14 = 48 dp target (was 44).
                padding: const EdgeInsets.all(14),
                decoration: _isRecording
                    ? BoxDecoration(
                        color: AyurezeTheme.remoteRed50,
                        shape: BoxShape.circle,
                      )
                    : IconCircle.of(IconTone.chat),
                child: AppIcon(
                  _isRecording ? AppIcons.stop : AppIcons.mic,
                  color: _isRecording ? Colors.white : IconTone.chat.ink,
                  accent: _isRecording ? null : IconTone.chat.body,
                  duotone: !_isRecording,
                  size: 20,
                ),
              ),
            ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: AyurezeTheme.surfaceMuted,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: TextField(
                  controller: _messageController,
                  decoration: InputDecoration(
                    hintText: _t(ScreenStrings.axHint),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    hintStyle: TextStyle(
                        fontSize: 14, color: AyurezeTheme.textSecondary),
                  ),
                  style: TextStyle(color: AyurezeTheme.textPrimary),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () => _sendMessage(),
              child: Container(
                // 14 + 20 + 14 = 48 dp target (was 44).
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AyurezeTheme.forestDeepFill,
                  shape: BoxShape.circle,
                ),
                child:
                    const AppIcon(AppIcons.send, color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChatMessage {
  final String text;
  final bool isMe;
  final DateTime time;
  final bool isError;
  final bool isSystem;

  /// A reply Astra generated (labelled as an AI draft).
  final bool isAiReply;

  ChatMessage({
    required this.text,
    required this.isMe,
    required this.time,
    this.isError = false,
    this.isSystem = false,
    this.isAiReply = false,
  });
}
