import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_look.dart';
import 'lively.dart';
import 'lively_glyphs.dart';

export 'lively_glyphs.dart' show LivelyGlyph, LivelyGlyphIcon;

/// The Lively search field and chat composer (flag
/// `doctor_lively_ui_enabled`): one search pill and one composer, used by
/// every search box and chat box in the Lively look. Flag off: the screens
/// keep their own fields; nothing here is built.
///
/// Motion (the rotating hints and the mic-to-send morph) never runs under
/// reduce motion: then the hint stays and the buttons swap at once.
bool livelyInputsMove(BuildContext context) =>
    !(MediaQuery.maybeDisableAnimationsOf(context) ?? false) &&
    TickerMode.of(context);

/// The fields' text: Manrope, the Lively ink.
TextStyle _body(double size,
        {FontWeight weight = FontWeight.w600, Color? color}) =>
    TextStyle(
        fontFamily: 'Manrope',
        fontSize: size,
        fontWeight: weight,
        letterSpacing: 0,
        color: color ?? Lively.ink);

/// The tinted 1 px edge and the focus glow of the Lively fields.
abstract class LivelyInputStyle {
  static Color get edge =>
      AppLook.pick(const Color(0x2E0F3D2E), const Color(0x339AD3B6));
  static Color get fill => Lively.card;
  static Color get fillLow =>
      AppLook.pick(const Color(0xFFF7FBF6), const Color(0xFF1F2B24));
  static Color get focus =>
      AppLook.pick(const Color(0xFF1B6B45), const Color(0xFF9AD3B6));
  static Color get micFill => Lively.soft;

  /// The send button: white arrow on green (3:1 or more in both looks).
  static Color get sendFill =>
      AppLook.pick(const Color(0xFF1B6B45), const Color(0xFF2E9E62));

  static BoxDecoration pill({required bool focused, double radius = 999}) =>
      BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [fillLow, fill]),
        border:
            Border.all(color: focused ? focus : edge, width: focused ? 1.5 : 1),
        boxShadow: [
          if (focused)
            BoxShadow(
                color: focus.withValues(alpha: 0.22),
                spreadRadius: 3,
                blurRadius: 0)
          else
            BoxShadow(
                color: AppLook.pick(
                    const Color(0x140F3D2E), const Color(0x44000000)),
                blurRadius: 14,
                offset: const Offset(0, 4)),
        ],
      );
}

/// Placeholder text that changes every [period] between [hints] (all
/// already translated). Still: the first hint only.
class LivelyRotatingHint extends StatefulWidget {
  final List<String> hints;
  final TextStyle style;
  final bool move;
  final Duration period;
  const LivelyRotatingHint(
      {super.key,
      required this.hints,
      required this.style,
      required this.move,
      this.period = const Duration(seconds: 3)});

  @override
  State<LivelyRotatingHint> createState() => _LivelyRotatingHintState();
}

class _LivelyRotatingHintState extends State<LivelyRotatingHint> {
  Timer? _timer;
  int _i = 0;

  void _arm() {
    _timer?.cancel();
    _timer = null;
    if (widget.move && widget.hints.length > 1) {
      _timer = Timer.periodic(widget.period, (_) {
        if (mounted) setState(() => _i = (_i + 1) % widget.hints.length);
      });
    } else {
      _i = 0;
    }
  }

  @override
  void initState() {
    super.initState();
    _arm();
  }

  @override
  void didUpdateWidget(LivelyRotatingHint old) {
    super.didUpdateWidget(old);
    if (old.move != widget.move || old.hints.length != widget.hints.length) {
      _arm();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text =
        widget.hints.isEmpty ? '' : widget.hints[_i % widget.hints.length];
    final child = Text(text,
        key: ValueKey('lively-hint-$_i'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: widget.style);
    if (!widget.move) return child;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
          alignment: AlignmentDirectional.centerStart,
          children: [...previous, if (current != null) current]),
      transitionBuilder: (c, a) => FadeTransition(
        opacity: a,
        child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.45), end: Offset.zero)
                .animate(a),
            child: c),
      ),
      child: child,
    );
  }
}

/// A small round tinted button inside a field (mic, clear): 48 dp target.
class LivelyFieldButton extends StatelessWidget {
  final LivelyGlyph glyph;
  final String label;
  final VoidCallback? onTap;
  final Color? background;
  final Color? ink;
  final double face;
  const LivelyFieldButton(
      {super.key,
      required this.glyph,
      required this.label,
      this.onTap,
      this.background,
      this.ink,
      this.face = 40});

  @override
  Widget build(BuildContext context) => Tooltip(
        message: label,
        child: Semantics(
          button: true,
          enabled: onTap != null,
          label: label,
          excludeSemantics: true,
          child: InkResponse(
            onTap: onTap,
            radius: 26,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: Container(
                  width: face,
                  height: face,
                  decoration: BoxDecoration(
                      color: background ?? LivelyInputStyle.micFill,
                      shape: BoxShape.circle),
                  child: Center(
                      child: LivelyGlyphIcon(glyph,
                          size: 22, color: ink ?? Lively.pineInk)),
                ),
              ),
            ),
          ),
        ),
      );
}

/// The Lively search: a pill with a soft fill and a tinted edge, the
/// rounded search glyph, hints that rotate (with motion), a clear (×)
/// button once there is text, a small round mic at the right end, and a
/// green glow ring while focused. 48 dp or more tall.
///
/// Without a [controller] it is a button ([onTap]) that opens a search
/// page, as the home's search does.
class LivelySearchField extends StatefulWidget {
  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// The field's own hint (translated); read by the screen reader.
  final String hint;

  /// More hints shown in turn (translated, neutral examples).
  final List<String> moreHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final VoidCallback? onTap;
  final VoidCallback? onMic;
  final String? micLabel;
  final String clearLabel;
  final Key? fieldKey;
  final Key? micKey;
  final TextInputAction textInputAction;
  final TextCapitalization textCapitalization;
  final bool autofocus;
  final TextStyle? textStyle;

  /// The glyph at the start (null: none, for a plain text field).
  final LivelyGlyph? leadingGlyph;

  /// The most characters the field takes (no counter shown).
  final int? maxLength;

  const LivelySearchField({
    super.key,
    this.controller,
    this.focusNode,
    required this.hint,
    this.moreHints = const [],
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.onTap,
    this.onMic,
    this.micLabel,
    required this.clearLabel,
    this.fieldKey,
    this.micKey,
    this.textInputAction = TextInputAction.search,
    this.textCapitalization = TextCapitalization.none,
    this.autofocus = false,
    this.textStyle,
    this.leadingGlyph = LivelyGlyph.search,
    this.maxLength,
  });

  @override
  State<LivelySearchField> createState() => _LivelySearchFieldState();
}

class _LivelySearchFieldState extends State<LivelySearchField> {
  FocusNode? _own;
  FocusNode get _focus => widget.focusNode ?? (_own ??= FocusNode());
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
    widget.controller?.addListener(_onText);
  }

  @override
  void didUpdateWidget(LivelySearchField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller?.removeListener(_onText);
      widget.controller?.addListener(_onText);
    }
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _own)?.removeListener(_onFocus);
      _focus.addListener(_onFocus);
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    widget.controller?.removeListener(_onText);
    _own?.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (mounted && _focused != _focus.hasFocus) {
      setState(() => _focused = _focus.hasFocus);
    }
  }

  void _onText() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final move = livelyInputsMove(context);
    final hintStyle = widget.textStyle?.copyWith(color: Lively.muted) ??
        _body(16, color: Lively.muted);
    final textStyle = widget.textStyle ?? _body(16);
    final hints = [widget.hint, ...widget.moreHints];
    final c = widget.controller;
    final empty = c == null || c.text.isEmpty;

    Widget middle;
    if (c == null) {
      // Read once, by the button over it.
      middle = ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: LivelyRotatingHint(hints: hints, style: hintStyle, move: move),
        ),
      );
    } else {
      final rotating = move && hints.length > 1;
      middle = Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [
          if (empty && rotating)
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: LivelyRotatingHint(
                        hints: hints, style: hintStyle, move: true),
                  ),
                ),
              ),
            ),
          TextField(
            key: widget.fieldKey,
            controller: c,
            focusNode: _focus,
            autofocus: widget.autofocus,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            textInputAction: widget.textInputAction,
            textCapitalization: widget.textCapitalization,
            inputFormatters: widget.maxLength == null
                ? null
                : [LengthLimitingTextInputFormatter(widget.maxLength)],
            style: textStyle,
            cursorColor: LivelyInputStyle.focus,
            decoration: InputDecoration(
              isDense: true,
              filled: false,
              hintText: widget.hint,
              // The rotating hint draws itself; this one is for the
              // screen reader.
              hintStyle: rotating
                  ? hintStyle.copyWith(color: Colors.transparent)
                  : hintStyle,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ],
      );
    }

    final row = Row(
      children: [
        const SizedBox(width: 16),
        if (widget.leadingGlyph != null) ...[
          LivelyGlyphIcon(widget.leadingGlyph!,
              size: 22, color: Lively.pineInk),
          const SizedBox(width: 10),
        ],
        Expanded(child: middle),
        if (!empty)
          LivelyFieldButton(
            key: const ValueKey('lively-search-clear'),
            glyph: LivelyGlyph.clear,
            label: widget.clearLabel,
            background: Colors.transparent,
            ink: Lively.muted,
            onTap: () {
              c.clear();
              widget.onClear?.call();
              widget.onChanged?.call('');
            },
          ),
        if (widget.onMic != null)
          KeyedSubtree(
            key: widget.micKey,
            child: LivelyFieldButton(
                glyph: LivelyGlyph.mic,
                label: widget.micLabel ?? '',
                onTap: widget.onMic),
          )
        else
          const SizedBox(width: 8),
        const SizedBox(width: 4),
      ],
    );

    final box = AnimatedContainer(
      key: const ValueKey('lively-search'),
      duration: move ? const Duration(milliseconds: 180) : Duration.zero,
      constraints: const BoxConstraints(minHeight: 52),
      decoration: LivelyInputStyle.pill(focused: _focused),
      child: row,
    );
    if (c != null) return box;
    // A button that opens the search page.
    return Stack(
      children: [
        box,
        Positioned.fill(
          right: widget.onMic == null ? 0 : 52,
          child: Semantics(
            button: true,
            label: widget.hint,
            excludeSemantics: true,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: widget.fieldKey,
                customBorder: const StadiumBorder(),
                onTap: widget.onTap,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The Lively chat composer: a floating rounded card that grows to five
/// lines, an attach button on the left where the screen has one, and on
/// the right the mic, which becomes the send button (a filled green
/// circle with a rounded arrow) once there is text. While the microphone
/// listens a live level ring shows round the mic. Sending: a spinner in
/// the send button, which is disabled.
///
/// Every label is the screen's own (passed in).
class LivelyComposer extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hint;
  final Key? fieldKey;
  final bool autofocus;
  final int maxLines;
  final TextInputAction textInputAction;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onSubmitted;

  /// Left of the field (attach).
  final Widget? leading;

  /// Between the field and mic / send (a camera button).
  final List<Widget> actions;

  final VoidCallback? onSend;
  final String sendLabel;
  final Key? sendKey;
  final bool sending;

  /// The mic. Null: the send button always shows.
  final VoidCallback? onMic;
  final String? micLabel;
  final Key? micKey;
  final LivelyGlyph micGlyph;

  /// Drawn in the mic instead of [micGlyph] (a state the glyphs have no
  /// picture for, such as "end the call").
  final Widget? micChild;

  /// The mic's fill (its state colour: listening, speaking...).
  final Color? micColor;

  /// The mic shows a spinner (understanding what was said).
  final bool micBusy;

  /// The microphone is open: a live level ring, and the mic stays even
  /// with text in the field.
  final bool listening;

  /// Keep the mic even with text (a voice chat is on).
  final bool micFirst;

  /// The live level (0..1) while [listening].
  final ValueNotifier<double>? level;

  /// Press and hold the mic (when the screen dictates on a hold).
  final GestureLongPressStartCallback? onMicHoldStart;
  final GestureLongPressEndCallback? onMicHoldEnd;
  final GestureLongPressMoveUpdateCallback? onMicHoldMove;

  /// The hold was taken away without the finger coming up (a system
  /// dialog cancels the pointer; an accepted long press reports no end).
  final VoidCallback? onMicHoldCancel;

  /// Above the field while listening ("Release to send").
  final String? listeningNote;

  /// Text style of the field.
  final TextStyle? textStyle;

  const LivelyComposer({
    super.key,
    required this.controller,
    this.focusNode,
    required this.hint,
    this.fieldKey,
    this.autofocus = false,
    this.maxLines = 5,
    this.textInputAction = TextInputAction.newline,
    this.textCapitalization = TextCapitalization.sentences,
    this.onSubmitted,
    this.leading,
    this.actions = const [],
    required this.onSend,
    required this.sendLabel,
    this.sendKey,
    this.sending = false,
    this.onMic,
    this.micLabel,
    this.micKey,
    this.micGlyph = LivelyGlyph.mic,
    this.micChild,
    this.micColor,
    this.micBusy = false,
    this.listening = false,
    this.micFirst = false,
    this.level,
    this.onMicHoldStart,
    this.onMicHoldEnd,
    this.onMicHoldMove,
    this.onMicHoldCancel,
    this.listeningNote,
    this.textStyle,
  });

  @override
  State<LivelyComposer> createState() => _LivelyComposerState();
}

class _LivelyComposerState extends State<LivelyComposer> {
  FocusNode? _own;
  FocusNode get _focus => widget.focusNode ?? (_own ??= FocusNode());
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
    widget.controller.addListener(_onText);
  }

  @override
  void didUpdateWidget(LivelyComposer old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_onText);
      widget.controller.addListener(_onText);
    }
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _own)?.removeListener(_onFocus);
      _focus.addListener(_onFocus);
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    widget.controller.removeListener(_onText);
    _own?.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (mounted && _focused != _focus.hasFocus) {
      setState(() => _focused = _focus.hasFocus);
    }
  }

  void _onText() {
    if (mounted) setState(() {});
  }

  /// Whether the send button shows (else the mic).
  bool get showsSend =>
      widget.onMic == null ||
      (widget.controller.text.trim().isNotEmpty &&
          !widget.listening &&
          !widget.micBusy &&
          !widget.micFirst);

  Widget _send() {
    final busy = widget.sending;
    return Tooltip(
      key: const ValueKey('lively-composer-send'),
      message: widget.sendLabel,
      child: Semantics(
        button: true,
        enabled: !busy,
        label: widget.sendLabel,
        excludeSemantics: true,
        child: InkResponse(
          key: widget.sendKey,
          onTap: busy ? null : widget.onSend,
          radius: 26,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: busy
                      ? LivelyInputStyle.sendFill.withValues(alpha: 0.7)
                      : LivelyInputStyle.sendFill,
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x331B6B45),
                        blurRadius: 10,
                        offset: Offset(0, 3)),
                  ],
                ),
                child: Center(
                  child: busy
                      ? const SizedBox.square(
                          key: ValueKey('lively-composer-sending'),
                          dimension: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              strokeCap: StrokeCap.round,
                              color: Colors.white))
                      : const LivelyGlyphIcon(LivelyGlyph.send,
                          size: 22, color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _mic() {
    final fill = widget.micColor ??
        (widget.listening
            ? LivelyInputStyle.sendFill
            : LivelyInputStyle.micFill);
    final ink = widget.micColor != null || widget.listening
        ? Colors.white
        : Lively.pineInk;
    return Tooltip(
      key: const ValueKey('lively-composer-mic'),
      message: widget.micLabel ?? '',
      child: Semantics(
        button: true,
        label: widget.micLabel,
        excludeSemantics: true,
        child: Listener(
          onPointerCancel: widget.onMicHoldCancel == null
              ? null
              : (_) => widget.onMicHoldCancel!(),
          child: GestureDetector(
          key: widget.micKey,
          behavior: HitTestBehavior.opaque,
          onTap: widget.onMic,
          onLongPressStart: widget.onMicHoldStart,
          onLongPressEnd: widget.onMicHoldEnd,
          onLongPressMoveUpdate: widget.onMicHoldMove,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (widget.listening)
                  LivelyLevelRing(
                      key: const ValueKey('lively-composer-level'),
                      level: widget.level,
                      color: LivelyInputStyle.sendFill,
                      size: 48),
                Container(
                  width: 40,
                  height: 40,
                  decoration:
                      BoxDecoration(color: fill, shape: BoxShape.circle),
                  child: Center(
                    child: widget.micBusy
                        ? SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                strokeCap: StrokeCap.round,
                                color: ink))
                        : widget.micChild ??
                            LivelyGlyphIcon(widget.micGlyph,
                                size: 22, color: ink),
                  ),
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final move = livelyInputsMove(context);
    final hintStyle = widget.textStyle?.copyWith(color: Lively.muted) ??
        _body(16, color: Lively.muted);
    final send = showsSend;
    final button = send ? _send() : _mic();
    final morph = AnimatedSwitcher(
      duration: move ? const Duration(milliseconds: 220) : Duration.zero,
      switchInCurve: Curves.easeOutBack,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (c, a) => ScaleTransition(
          scale: Tween(begin: 0.6, end: 1.0).animate(a),
          child: FadeTransition(opacity: a, child: c)),
      child: KeyedSubtree(key: ValueKey(send ? 'send' : 'mic'), child: button),
    );
    final note = widget.listening ? widget.listeningNote : null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Semantics(
              liveRegion: true,
              child: Text(note,
                  key: const ValueKey('lively-composer-note'),
                  textAlign: TextAlign.center,
                  style:
                      _body(14, weight: FontWeight.w700, color: Lively.muted)),
            ),
          ),
        AnimatedContainer(
          key: const ValueKey('lively-composer'),
          duration: move ? const Duration(milliseconds: 180) : Duration.zero,
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
          decoration: LivelyInputStyle.pill(focused: _focused, radius: 28),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (widget.leading != null)
                widget.leading!
              else
                const SizedBox(width: 14),
              Expanded(
                child: TextField(
                  key: widget.fieldKey,
                  controller: widget.controller,
                  focusNode: _focus,
                  autofocus: widget.autofocus,
                  minLines: 1,
                  maxLines: widget.maxLines,
                  textInputAction: widget.textInputAction,
                  textCapitalization: widget.textCapitalization,
                  onSubmitted: widget.onSubmitted,
                  cursorColor: LivelyInputStyle.focus,
                  style: widget.textStyle ?? _body(16),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: false,
                    hintText: widget.hint,
                    hintStyle: hintStyle,
                    hintMaxLines: 2,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              ...widget.actions,
              morph,
            ],
          ),
        ),
      ],
    );
  }
}

/// An attach (+) or other small button for the composer's left side.
class LivelyComposerButton extends StatelessWidget {
  final LivelyGlyph glyph;
  final String label;
  final VoidCallback? onTap;
  final Key? buttonKey;
  const LivelyComposerButton(
      {super.key,
      required this.glyph,
      required this.label,
      this.onTap,
      this.buttonKey});

  @override
  Widget build(BuildContext context) => KeyedSubtree(
        key: buttonKey,
        child: LivelyFieldButton(
            glyph: glyph,
            label: label,
            onTap: onTap,
            background: Colors.transparent,
            ink: Lively.pineInk),
      );
}
