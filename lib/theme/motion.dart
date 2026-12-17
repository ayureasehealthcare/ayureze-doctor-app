// lib/theme/motion.dart
//
// Motion tokens and the pieces of the doctor app's motion polish (flag
// `doctor_motion_polish_enabled`, off unless the gate says on). The same
// tokens and rules as the patient app (Patientapp docs/MOTION.md);
// docs/MOTION.md here lists every animation and the frequent actions left
// still on purpose.
//
// The rules: gate by frequency (100+ a day: no motion; tens a day: press
// feedback only; occasional: standard; rare: the delight budget); only
// transform and opacity move; nothing enters from scale 0; no ease-in on
// UI; reduce motion keeps short fades and drops every move and scale.
//
// Flag off: every piece returns its child, or calls Flutter's own function,
// exactly as before (zero change).

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../services/core_flags.dart';

/// Durations and curves for UI motion.
abstract class MotionTokens {
  // Curves. No ease-in anywhere on UI.

  /// The default for things entering and leaving.
  static const Curve easeOutStrong = Cubic(0.23, 1, 0.32, 1);

  /// Things moving from one place on screen to another.
  static const Curve easeInOutStrong = Cubic(0.77, 0, 0.175, 1);

  /// Bottom sheets.
  static const Curve drawer = Cubic(0.32, 0.72, 0, 1);

  /// Most movement (was easeOutCubic).
  static const Curve standard = easeOutStrong;

  /// On-screen moves (was easeOutBack; the celebration uses a spring).
  static const Curve emphasised = easeInOutStrong;

  /// A `reverseCurve` for things leaving: the entrance played back, so the
  /// exit starts fast like the entrance does (was easeInCubic).
  static const Curve exit = FlippedCurve(easeOutStrong);

  // Durations. UI stays under 300 ms except sheets, dialogs, snackbars.

  /// Press feedback (scale down / back).
  static const press = Duration(milliseconds: 120);

  /// Small popovers and tooltips.
  static const popover = Duration(milliseconds: 160);

  /// Dropdowns and menus.
  static const menu = Duration(milliseconds: 200);

  /// Dialogs: in and out.
  static const dialogIn = Duration(milliseconds: 200);
  static const dialogOut = Duration(milliseconds: 150);

  /// Bottom sheets: in and out.
  static const sheetIn = Duration(milliseconds: 350);
  static const sheetOut = Duration(milliseconds: 300);

  /// Page push.
  static const page = Duration(milliseconds: 300);

  /// Snackbars: in and out.
  static const snackIn = Duration(milliseconds: 300);
  static const snackOut = Duration(milliseconds: 250);

  /// Expand / collapse.
  static const expand = Duration(milliseconds: 200);

  /// The fade that stays under reduce motion.
  static const reducedFade = Duration(milliseconds: 150);

  /// Old names, kept: a short fade, a menu, a page.
  static const short = reducedFade;
  static const medium = menu;
  static const long = page;

  /// The pressed scale of buttons and cards.
  static const pressScale = 0.97;

  /// Where things that scale in start (never from 0).
  static const enterScale = 0.96;

  /// Between list items as they enter; only the first [staggerMax] move.
  static const staggerStep = Duration(milliseconds: 50);
  static const staggerMax = 6;

  /// One list item's entrance.
  static const staggerItem = Duration(milliseconds: 250);

  /// The success check drawing in.
  static const check = Duration(milliseconds: 300);

  /// One sweep of the loading skeleton (linear: constant motion).
  static const shimmer = Duration(milliseconds: 1200);

  /// The celebration pop (bounce about 0.2).
  static final SpringDescription celebrateSpring =
      SpringDescription.withDampingRatio(mass: 1, stiffness: 260, ratio: 0.8);

  /// A bottom sheet let go after a drag (bounce about 0.2).
  static final SpringDescription sheetSpring =
      SpringDescription.withDampingRatio(mass: 1, stiffness: 420, ratio: 0.8);
}

// Controllers that may play the reduce-motion fade use
// [AnimationBehavior.preserve], so the phone's "remove animations" setting
// does not shrink the 150 ms fade to nothing.

/// Whether the polish plays.
abstract class MotionPolish {
  /// The flag (`doctor_motion_polish_enabled`, a feature switch).
  static bool get flagOn => CoreFlags.isFeatureOn(CoreFlags.motionPolish);

  /// The phone asks for less motion.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// The flag is on and nothing asks for less motion.
  static bool moves(BuildContext context) => flagOn && !reduced(context);

  /// A light selection tick for a primary action (flag on only; not
  /// motion, so reduce motion keeps it).
  static void tick() {
    if (flagOn) HapticFeedback.selectionClick();
  }

  /// The celebration-tier haptic for a rare success (prescription sent,
  /// consultation completed). Flag on only; reduce motion keeps it.
  static void celebrate() {
    if (flagOn) HapticFeedback.mediumImpact();
  }

  /// The expand / collapse style for an [ExpansionTile]: null with the flag
  /// off (Flutter's own); the strong ease-out at 200 ms; none under reduce
  /// motion (a size change, not a fade).
  static AnimationStyle? expandStyle(BuildContext context) {
    if (!flagOn) return null;
    if (reduced(context)) return AnimationStyle.noAnimation;
    return AnimationStyle(
      curve: MotionTokens.easeOutStrong,
      reverseCurve: MotionTokens.exit,
      duration: MotionTokens.expand,
    );
  }
}

/// Shrinks [child] to [MotionTokens.pressScale] while a finger is down
/// (120 ms each way, retargeting from where it is if the finger lifts
/// early). Feedback, tens of times a day: nothing else moves. It only listens: taps still reach [child].
class PressScale extends StatefulWidget {
  final Widget child;
  const PressScale({super.key, required this.child});

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    if (!MotionPolish.flagOn) return widget.child;
    final moves = !MotionPolish.reduced(context);
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down && moves ? MotionTokens.pressScale : 1.0,
        duration: moves ? MotionTokens.press : Duration.zero,
        curve: MotionTokens.standard,
        child: widget.child,
      ),
    );
  }
}

/// A pressed state for a tappable built from a bare [GestureDetector]
/// (no ink): [child] dims to 70 % while a finger is down. Not motion, so it
/// holds with the flag off and with reduce motion; with the flag on it
/// also takes the [PressScale] shrink. It only listens: taps still reach
/// [child].
class PressDim extends StatefulWidget {
  final Widget child;
  const PressDim({super.key, required this.child});

  @override
  State<PressDim> createState() => _PressDimState();
}

class _PressDimState extends State<PressDim> {
  bool _down = false;
  Offset? _start;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (e) {
          _start = e.position;
          _set(true);
        },
        // A swipe or scroll through it is not a press.
        onPointerMove: (e) {
          final s = _start;
          if (s != null && (e.position - s).distance > kTouchSlop) {
            _set(false);
          }
        },
        onPointerUp: (_) => _set(false),
        onPointerCancel: (_) => _set(false),
        child: PressScale(
          child: AnimatedOpacity(
            opacity: _down ? 0.7 : 1,
            duration: MotionPolish.reduced(context)
                ? Duration.zero
                : const Duration(milliseconds: 90),
            child: widget.child,
          ),
        ),
      );
}

/// Fades and lifts [child] in once, [index] x 50 ms after it first shows.
/// Items from [MotionTokens.staggerMax] on show at once. Reduce motion: a
/// 150 ms fade, all together, no lift.
///
/// With a [scope] (say 'home') the entrance plays on that screen's first
/// load in this run of the app only: coming back to it, or a rebuild that
/// makes new cards, shows them at once.
class StaggerIn extends StatefulWidget {
  final int index;
  final String? scope;
  final Widget child;
  const StaggerIn({
    super.key,
    required this.index,
    this.scope,
    required this.child,
  });

  static final Set<String> _played = {};

  /// Forget which screens have played their entrance (tests).
  @visibleForTesting
  static void resetPlayed() => _played.clear();

  @override
  State<StaggerIn> createState() => _StaggerInState();
}

class _StaggerInState extends State<StaggerIn>
    with SingleTickerProviderStateMixin {
  AnimationController? _c;
  Animation<double>? _a;
  bool _decided = false;
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_decided) return;
    _decided = true;
    final i = widget.index;
    if (!MotionPolish.flagOn || i < 0 || i >= MotionTokens.staggerMax) {
      return;
    }
    final scope = widget.scope;
    if (scope != null) {
      if (StaggerIn._played.contains(scope)) return;
    }
    _still = MotionPolish.reduced(context);
    final delay = _still ? Duration.zero : MotionTokens.staggerStep * i;
    final total =
        delay + (_still ? MotionTokens.reducedFade : MotionTokens.staggerItem);
    final c = AnimationController(
        animationBehavior: AnimationBehavior.preserve,
        vsync: this,
        duration: total);
    _c = c;
    _a = CurvedAnimation(
      parent: c,
      curve: Interval(
        delay.inMicroseconds / total.inMicroseconds,
        1,
        curve: MotionTokens.standard,
      ),
    );
    // Cards that arrive while the first entrance runs still play; once
    // one has finished, the screen has had its entrance.
    if (scope != null) {
      c.addStatusListener((st) {
        if (st == AnimationStatus.completed) StaggerIn._played.add(scope);
      });
    }
    c.forward();
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = _a;
    // Flag off or never animated: as is.
    if (a == null || !MotionPolish.flagOn) return widget.child;
    // Reduce motion (then or now): the fade alone.
    if (_still || MotionPolish.reduced(context)) {
      return FadeTransition(opacity: a, child: widget.child);
    }
    return FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.06),
          end: Offset.zero,
        ).animate(a),
        child: widget.child,
      ),
    );
  }
}

/// [unchecked] until [checked]; then a bold check in [color]. When
/// [checked] turns true while it shows (and the flag is on) the check draws
/// in over 300 ms; otherwise it is simply there. Flag off: [unchecked]
/// stays as it was ([checkedChild] or [unchecked] is shown by the caller's
/// own rule), so callers pass the same widgets they used before.
class DrawInCheck extends StatefulWidget {
  final bool checked;
  final Widget unchecked;

  /// What the caller showed for "checked" before the polish (flag off).
  final Widget checkedChild;
  final Color color;
  final double size;

  const DrawInCheck({
    super.key,
    required this.checked,
    required this.unchecked,
    required this.checkedChild,
    required this.color,
    this.size = 24,
  });

  @override
  State<DrawInCheck> createState() => _DrawInCheckState();
}

class _DrawInCheckState extends State<DrawInCheck>
    with TickerProviderStateMixin {
  // Made on first use, so a check that never shows checked (or the flag
  // off) holds no ticker.
  AnimationController? _ctrl;
  AnimationController get _c => _ctrl ??= AnimationController(
        animationBehavior: AnimationBehavior.preserve,
        vsync: this,
        duration: MotionTokens.check,
        value: 1,
      );

  // The spring pop (0.96 -> 1), unbounded so the spring can settle.
  AnimationController? _popCtrl;
  AnimationController get _pop =>
      _popCtrl ??= AnimationController.unbounded(vsync: this, value: 1);

  bool _still = false;

  @override
  void didUpdateWidget(DrawInCheck old) {
    super.didUpdateWidget(old);
    if (widget.checked && !old.checked && MotionPolish.flagOn) {
      _still = MotionPolish.reduced(context);
      // Reduce motion: the whole check fades in (150 ms), nothing scales.
      _c.duration = _still ? MotionTokens.reducedFade : MotionTokens.check;
      _c.forward(from: 0);
      if (!_still) {
        _pop.animateWith(
          SpringSimulation(
            MotionTokens.celebrateSpring,
            0,
            1,
            0,
            tolerance: const Tolerance(distance: 0.001, velocity: 0.01),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    _popCtrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.checked) return widget.unchecked;
    if (!MotionPolish.flagOn) return widget.checkedChild;
    final still = _still || MotionPolish.reduced(context);
    return Center(
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: Listenable.merge([_c, _pop]),
          builder: (context, _) {
            final t = _c.value.clamp(0.0, 1.0);
            final paint = CustomPaint(
              painter: CheckPainter(
                progress: still ? 1 : MotionTokens.standard.transform(t),
                color: widget.color,
              ),
            );
            if (still) return Opacity(opacity: t, child: paint);
            return Transform.scale(
              scale: MotionTokens.enterScale +
                  (1 - MotionTokens.enterScale) * _pop.value,
              child: paint,
            );
          },
        ),
      ),
    );
  }
}

/// A rounded, bold check drawn up to [progress] (0..1) of its length.
class CheckPainter extends CustomPainter {
  final double progress;
  final Color color;
  const CheckPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final s = size.shortestSide;
    final path = Path()
      ..moveTo(s * 0.2, s * 0.53)
      ..lineTo(s * 0.42, s * 0.74)
      ..lineTo(s * 0.8, s * 0.3);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.13
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final out = Path();
    for (final m in path.computeMetrics()) {
      out.addPath(
        m.extractPath(0, m.length * progress.clamp(0.0, 1.0)),
        Offset.zero,
      );
    }
    canvas.drawPath(out, paint);
  }

  @override
  bool shouldRepaint(CheckPainter old) =>
      old.progress != progress || old.color != color;
}

/// Owns a [CurvedAnimation] over [parent] (made once, disposed with the
/// widget) so transitions built on every frame do not leak listeners.
class _Curved extends StatefulWidget {
  final Animation<double> parent;
  final Curve curve;
  final Curve reverseCurve;
  final Widget Function(Animation<double> a) builder;
  const _Curved({
    required this.parent,
    required this.curve,
    required this.reverseCurve,
    required this.builder,
  });

  @override
  State<_Curved> createState() => _CurvedState();
}

class _CurvedState extends State<_Curved> {
  late CurvedAnimation _a = _make();

  CurvedAnimation _make() => CurvedAnimation(
        parent: widget.parent,
        curve: widget.curve,
        reverseCurve: widget.reverseCurve,
      );

  @override
  void didUpdateWidget(_Curved old) {
    super.didUpdateWidget(old);
    if (old.parent != widget.parent ||
        old.curve != widget.curve ||
        old.reverseCurve != widget.reverseCurve) {
      _a.dispose();
      _a = _make();
    }
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_a);
}

/// Page push (occasional; spatial consistency): the new page fades in while
/// rising 8 % with the strong ease-out over the route's 300 ms, and leaves
/// the way it came. Reduce motion: a 150 ms fade, no rise.
abstract class MotionPolishTransition {
  static Widget build(
    BuildContext context,
    Animation<double> animation,
    Widget child,
  ) {
    if (MotionPolish.reduced(context)) {
      return FadeTransition(
        opacity: animation.drive(CurveTween(curve: const Interval(0, 0.5))),
        child: child,
      );
    }
    return _Curved(
      parent: animation,
      curve: MotionTokens.easeOutStrong,
      reverseCurve: MotionTokens.exit,
      builder: (a) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.08),
            end: Offset.zero,
          ).animate(a),
          child: child,
        ),
      ),
    );
  }

  /// Dialogs (occasional; prevents a jarring change): centred, 0.96 -> 1
  /// plus a fade, 200 ms in and 150 ms out. Reduce motion: the fade alone.
  static Widget dialog(
    BuildContext context,
    Animation<double> animation,
    Widget child,
  ) {
    if (MotionPolish.reduced(context)) {
      return FadeTransition(
        opacity: animation.drive(CurveTween(curve: const Interval(0, 0.75))),
        child: child,
      );
    }
    return _Curved(
      parent: animation,
      curve: MotionTokens.easeOutStrong,
      reverseCurve: MotionTokens.exit,
      builder: (a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween(begin: MotionTokens.enterScale, end: 1.0).animate(a),
          child: child,
        ),
      ),
    );
  }
}

/// A Material dialog route with the polished entrance (see
/// [MotionPolishTransition.dialog]).
class MotionDialogRoute<T> extends DialogRoute<T> {
  MotionDialogRoute({
    required super.context,
    required super.builder,
    super.themes,
    super.barrierColor,
    super.barrierDismissible,
    super.barrierLabel,
    super.useSafeArea,
    super.settings,
    super.requestFocus,
    super.anchorPoint,
    super.traversalEdgeBehavior,
    super.fullscreenDialog,
  });

  @override
  Duration get transitionDuration => MotionTokens.dialogIn;

  @override
  Duration get reverseTransitionDuration => MotionTokens.dialogOut;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) =>
      MotionPolishTransition.dialog(context, animation, child);
}

/// [showDialog], polished when the flag is on. Flag off, or a caller that
/// set its own [animationStyle]: Flutter's [showDialog] with the same
/// arguments (zero change).
Future<T?> showPolishedDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  Color? barrierColor,
  String? barrierLabel,
  bool useSafeArea = true,
  bool useRootNavigator = true,
  RouteSettings? routeSettings,
  Offset? anchorPoint,
  TraversalEdgeBehavior? traversalEdgeBehavior,
  bool fullscreenDialog = false,
  bool? requestFocus,
  AnimationStyle? animationStyle,
}) {
  if (!MotionPolish.flagOn || animationStyle != null) {
    return showDialog<T>(
      context: context,
      builder: builder,
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
      barrierLabel: barrierLabel,
      useSafeArea: useSafeArea,
      useRootNavigator: useRootNavigator,
      routeSettings: routeSettings,
      anchorPoint: anchorPoint,
      traversalEdgeBehavior: traversalEdgeBehavior,
      fullscreenDialog: fullscreenDialog,
      requestFocus: requestFocus,
      animationStyle: animationStyle,
    );
  }
  final nav = Navigator.of(context, rootNavigator: useRootNavigator);
  return nav.push<T>(
    MotionDialogRoute<T>(
      context: context,
      builder: builder,
      themes: InheritedTheme.capture(from: context, to: nav.context),
      barrierColor: barrierColor ??
          DialogTheme.of(context).barrierColor ??
          Theme.of(context).dialogTheme.barrierColor ??
          Colors.black54,
      barrierDismissible: barrierDismissible,
      barrierLabel: barrierLabel,
      useSafeArea: useSafeArea,
      settings: routeSettings,
      anchorPoint: anchorPoint,
      traversalEdgeBehavior:
          traversalEdgeBehavior ?? TraversalEdgeBehavior.closedLoop,
      requestFocus: requestFocus,
      fullscreenDialog: fullscreenDialog,
    ),
  );
}

/// The curve that, under Flutter's own modal-sheet curve ([_sheetBase]),
/// puts the sheet on screen along [target]: the sheet's curve is fixed
/// inside Flutter, so the controller runs the difference.
class _UnderSheetCurve extends Curve {
  final Curve target;
  final bool exit;
  const _UnderSheetCurve(this.target, {this.exit = false});

  // Easing.legacyDecelerate, which Flutter's modal sheet applies.
  static const Curve _sheetBase = Cubic(0, 0, 0.2, 1);

  static double _inverse(double y) {
    var lo = 0.0, hi = 1.0;
    for (var i = 0; i < 24; i++) {
      final mid = (lo + hi) / 2;
      if (_sheetBase.transform(mid) < y) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return (lo + hi) / 2;
  }

  @override
  double transformInternal(double t) => exit
      ? 1 - _inverse(1 - target.transform(t))
      : _inverse(target.transform(t));
}

/// The sheet's controller: in and out along the drawer curve; let go after
/// a drag, it springs from the finger's speed (bounce about 0.2). Reduce
/// motion: a 150 ms fade (see [MotionSheetRoute]).
class _SheetController extends AnimationController {
  final bool still;
  TickerFuture? _closing;

  _SheetController({required super.vsync, required this.still})
      : super(
          // Reduce motion keeps its short fade at full length.
          animationBehavior: AnimationBehavior.preserve,
          duration: still ? MotionTokens.reducedFade : MotionTokens.sheetIn,
          reverseDuration:
              still ? MotionTokens.reducedFade : MotionTokens.sheetOut,
        );

  @override
  TickerFuture forward({double? from}) {
    _closing = null;
    if (still) return super.forward(from: from);
    if (from != null) value = from;
    return animateTo(
      upperBound,
      curve: const _UnderSheetCurve(MotionTokens.drawer),
    );
  }

  @override
  TickerFuture reverse({double? from}) {
    // Already springing shut from a drag: let it finish.
    final closing = _closing;
    if (closing != null && isAnimating && from == null) return closing;
    if (still) return super.reverse(from: from);
    if (from != null) value = from;
    return animateBack(
      lowerBound,
      curve: const _UnderSheetCurve(MotionTokens.drawer, exit: true),
    );
  }

  @override
  TickerFuture fling({
    double velocity = 1.0,
    SpringDescription? springDescription,
    AnimationBehavior? animationBehavior,
  }) {
    if (still) return velocity < 0 ? reverse() : forward();
    final sim = SpringSimulation(
      MotionTokens.sheetSpring,
      value,
      velocity < 0 ? lowerBound : upperBound,
      velocity,
      tolerance: const Tolerance(distance: 0.001, velocity: 0.01),
    );
    if (velocity < 0) return _closing = animateBackWith(sim);
    _closing = null;
    return animateWith(sim);
  }
}

/// Reduce motion: the sheet sits in place while it fades (a drag still
/// moves it under the finger).
class _InPlace extends Animation<double> with AnimationWithParentMixin<double> {
  @override
  final AnimationController parent;
  _InPlace(this.parent);

  @override
  double get value =>
      parent.isAnimating ? (parent.value > 0 ? 1.0 : 0.0) : parent.value;
}

/// A modal bottom sheet (occasional; spatial consistency): rises on the
/// drawer curve (350 ms in, 300 ms out, sliding back down), and springs
/// when let go after a drag. Reduce motion: a 150 ms fade in place.
class MotionSheetRoute<T> extends ModalBottomSheetRoute<T> {
  final _SheetController _sheet;

  MotionSheetRoute._({
    required _SheetController sheet,
    required super.builder,
    super.capturedThemes,
    super.barrierLabel,
    super.barrierOnTapHint,
    super.backgroundColor,
    super.elevation,
    super.shape,
    super.clipBehavior,
    super.constraints,
    super.modalBarrierColor,
    super.isDismissible,
    super.enableDrag,
    super.showDragHandle,
    required super.isScrollControlled,
    super.scrollControlDisabledMaxHeightRatio,
    super.settings,
    super.anchorPoint,
    super.useSafeArea,
    super.requestFocus,
  })  : _sheet = sheet,
        super(transitionAnimationController: sheet);

  @override
  Animation<double> createAnimation() =>
      _sheet.still ? _InPlace(_sheet) : super.createAnimation();

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final built = super.buildTransitions(
      context,
      animation,
      secondaryAnimation,
      child,
    );
    return _sheet.still ? FadeTransition(opacity: _sheet, child: built) : built;
  }

  @override
  void dispose() {
    super.dispose();
    _sheet.dispose();
  }
}

/// [showModalBottomSheet], polished when the flag is on. Flag off, or a
/// caller with its own controller or animation style: Flutter's
/// [showModalBottomSheet] with the same arguments (zero change).
Future<T?> showPolishedSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  Color? backgroundColor,
  String? barrierLabel,
  double? elevation,
  ShapeBorder? shape,
  Clip? clipBehavior,
  BoxConstraints? constraints,
  Color? barrierColor,
  bool isScrollControlled = false,
  double scrollControlDisabledMaxHeightRatio = 9.0 / 16.0,
  bool useRootNavigator = false,
  bool isDismissible = true,
  bool enableDrag = true,
  bool? showDragHandle,
  bool useSafeArea = false,
  RouteSettings? routeSettings,
  AnimationController? transitionAnimationController,
  Offset? anchorPoint,
  AnimationStyle? sheetAnimationStyle,
  bool? requestFocus,
}) {
  if (!MotionPolish.flagOn ||
      transitionAnimationController != null ||
      sheetAnimationStyle != null) {
    return showModalBottomSheet<T>(
      context: context,
      builder: builder,
      backgroundColor: backgroundColor,
      barrierLabel: barrierLabel,
      elevation: elevation,
      shape: shape,
      clipBehavior: clipBehavior,
      constraints: constraints,
      barrierColor: barrierColor,
      isScrollControlled: isScrollControlled,
      scrollControlDisabledMaxHeightRatio: scrollControlDisabledMaxHeightRatio,
      useRootNavigator: useRootNavigator,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      showDragHandle: showDragHandle,
      useSafeArea: useSafeArea,
      routeSettings: routeSettings,
      transitionAnimationController: transitionAnimationController,
      anchorPoint: anchorPoint,
      sheetAnimationStyle: sheetAnimationStyle,
      requestFocus: requestFocus,
    );
  }
  final nav = Navigator.of(context, rootNavigator: useRootNavigator);
  final words = MaterialLocalizations.of(context);
  return nav.push<T>(
    MotionSheetRoute<T>._(
      sheet: _SheetController(vsync: nav, still: MotionPolish.reduced(context)),
      builder: builder,
      capturedThemes: InheritedTheme.capture(from: context, to: nav.context),
      isScrollControlled: isScrollControlled,
      scrollControlDisabledMaxHeightRatio: scrollControlDisabledMaxHeightRatio,
      barrierLabel: barrierLabel ?? words.scrimLabel,
      barrierOnTapHint: words.scrimOnTapHint(words.bottomSheetLabel),
      backgroundColor: backgroundColor,
      elevation: elevation,
      shape: shape,
      clipBehavior: clipBehavior,
      constraints: constraints,
      isDismissible: isDismissible,
      modalBarrierColor:
          barrierColor ?? Theme.of(context).bottomSheetTheme.modalBarrierColor,
      enableDrag: enableDrag,
      showDragHandle: showDragHandle,
      settings: routeSettings,
      anchorPoint: anchorPoint,
      useSafeArea: useSafeArea,
      requestFocus: requestFocus,
    ),
  );
}

/// Snackbars (occasional; feedback). Flag on: a newer message takes the
/// place of the one showing (no queue of stale messages), 300 ms in and
/// 250 ms out the way it came. Reduce motion: a 150 ms fade in and out,
/// nothing moves (Flutter's own entrance reveals the bar's height, so the
/// bar appears at once, transparent, and its face fades in inside it).
/// Flag off: [ScaffoldMessengerState.showSnackBar] as before.
extension PolishedSnackBar on ScaffoldMessengerState {
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>
      showPolishedSnackBar(SnackBar snackBar) {
    if (!MotionPolish.flagOn) return showSnackBar(snackBar);
    hideCurrentSnackBar();
    // The messenger sits above the app's own MediaQuery overrides, so ask
    // the platform too.
    if (MotionPolish.reduced(context) ||
        WidgetsBinding.instance.platformDispatcher.accessibilityFeatures
            .disableAnimations) {
      // Material 3's floating exit is a fade alone; the entrance is ours.
      return showSnackBar(
        _fadeOnly(snackBar),
        snackBarAnimationStyle: const AnimationStyle(
          duration: Duration.zero,
          reverseDuration: MotionTokens.reducedFade,
        ),
      );
    }
    return showSnackBar(
      snackBar,
      snackBarAnimationStyle: const AnimationStyle(
        duration: MotionTokens.snackIn,
        reverseDuration: MotionTokens.snackOut,
      ),
    );
  }

  /// [s] with its face (colour, shape, text, action) drawn inside a 150 ms
  /// fade, on a transparent bar.
  SnackBar _fadeOnly(SnackBar s) {
    final theme = Theme.of(context);
    final st = theme.snackBarTheme;
    final scheme = theme.colorScheme;
    final action = s.action;
    final face = Material(
      color: s.backgroundColor ?? st.backgroundColor ?? scheme.inverseSurface,
      elevation: s.elevation ?? st.elevation ?? 6,
      shape: s.shape ??
          st.shape ??
          const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(4)),
          ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: s.padding ??
            EdgeInsetsDirectional.only(
              start: 16,
              end: action == null ? 16 : 8,
              top: 14,
              bottom: 14,
            ),
        child: DefaultTextStyle(
          style: st.contentTextStyle ??
              theme.textTheme.bodyMedium!.copyWith(
                color: scheme.onInverseSurface,
              ),
          child: Row(
            children: [
              Expanded(child: s.content),
              if (action != null)
                TextButton(
                  onPressed: () {
                    hideCurrentSnackBar(reason: SnackBarClosedReason.action);
                    action.onPressed();
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: action.textColor ??
                        st.actionTextColor ??
                        scheme.inversePrimary,
                  ),
                  child: Text(action.label),
                ),
            ],
          ),
        ),
      ),
    );
    return SnackBar(
      key: s.key,
      content: _FadeIn(child: face),
      backgroundColor: Colors.transparent,
      elevation: 0,
      padding: EdgeInsets.zero,
      margin: s.margin,
      width: s.width,
      behavior: s.behavior,
      duration: s.duration,
      onVisible: s.onVisible,
      dismissDirection: s.dismissDirection,
      clipBehavior: Clip.none,
    );
  }
}

/// Fades [child] in over [MotionTokens.reducedFade], once.
class _FadeIn extends StatefulWidget {
  final Widget child;
  const _FadeIn({required this.child});

  @override
  State<_FadeIn> createState() => _FadeInState();
}

class _FadeInState extends State<_FadeIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    animationBehavior: AnimationBehavior.preserve,
    vsync: this,
    duration: MotionTokens.reducedFade,
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _c, child: widget.child);
}

/// A rare success (prescription sent, consultation completed):
/// [child] pops in on a gentle spring from 0.96 with a fade, and the
/// celebration haptic plays once. [play] false (say, coming back to a
/// result): simply there. Reduce motion: a 150 ms fade, no pop (the haptic
/// stays). Flag off: [child] as is.
class SuccessMoment extends StatefulWidget {
  final Widget child;
  final bool play;
  const SuccessMoment({super.key, this.play = true, required this.child});

  @override
  State<SuccessMoment> createState() => _SuccessMomentState();
}

class _SuccessMomentState extends State<SuccessMoment>
    with SingleTickerProviderStateMixin {
  AnimationController? _c;
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c != null || !widget.play || !MotionPolish.flagOn) return;
    _still = MotionPolish.reduced(context);
    if (_still) {
      _c = AnimationController(
          animationBehavior: AnimationBehavior.preserve,
          vsync: this,
          duration: MotionTokens.reducedFade)
        ..forward();
    } else {
      _c = AnimationController.unbounded(vsync: this, value: 0)
        ..animateWith(
          SpringSimulation(
            MotionTokens.celebrateSpring,
            0,
            1,
            0,
            tolerance: const Tolerance(distance: 0.001, velocity: 0.01),
          ),
        );
    }
    MotionPolish.celebrate();
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (c == null || !MotionPolish.flagOn) return widget.child;
    return AnimatedBuilder(
      animation: c,
      child: widget.child,
      builder: (context, child) {
        final v = c.value;
        final faded = Opacity(
          opacity: (_still ? v : v * 1.6).clamp(0.0, 1.0),
          child: child,
        );
        if (_still) return faded;
        return Transform.scale(
          scale: MotionTokens.enterScale + (1 - MotionTokens.enterScale) * v,
          child: faded,
        );
      },
    );
  }
}

/// The check of a [SuccessMoment]: a filled circle whose check draws in
/// (300 ms, strong ease-out). Reduce motion: the full check, faded in.
class SuccessCheck extends StatefulWidget {
  final double size;
  final Color color;
  const SuccessCheck({super.key, this.size = 44, required this.color});

  @override
  State<SuccessCheck> createState() => _SuccessCheckState();
}

class _SuccessCheckState extends State<SuccessCheck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    animationBehavior: AnimationBehavior.preserve,
    vsync: this,
    duration: MotionTokens.check,
  );
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.status != AnimationStatus.dismissed) return;
    _still = MotionPolish.reduced(context);
    _c.duration = _still ? MotionTokens.reducedFade : MotionTokens.check;
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        excludeSemantics: true,
        child: SizedBox.square(
          dimension: widget.size,
          child: DecoratedBox(
            decoration:
                BoxDecoration(color: widget.color, shape: BoxShape.circle),
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final painted = CustomPaint(
                  painter: CheckPainter(
                    progress: _still
                        ? 1
                        : MotionTokens.easeOutStrong.transform(_c.value),
                    color: Colors.white,
                  ),
                );
                return _still
                    ? Opacity(opacity: _c.value, child: painted)
                    : painted;
              },
            ),
          ),
        ),
      );
}

/// Loading placeholders: [lines] rounded grey bars with a light band
/// sweeping across, linear, 1.2 s a sweep (constant motion, so linear).
/// Reduce motion: the same bars, static grey.
class SkeletonLines extends StatefulWidget {
  final int lines;
  final Color base;
  const SkeletonLines({
    super.key,
    this.lines = 3,
    this.base = const Color(0xFFE3E8E1),
  });

  @override
  State<SkeletonLines> createState() => _SkeletonLinesState();
}

class _SkeletonLinesState extends State<SkeletonLines>
    with SingleTickerProviderStateMixin {
  AnimationController? _c;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MotionPolish.reduced(context);
    if (still) {
      _c?.dispose();
      _c = null;
    } else {
      _c ??= AnimationController(vsync: this, duration: MotionTokens.shimmer)
        ..repeat();
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget bars = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < widget.lines; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          FractionallySizedBox(
            widthFactor: i == widget.lines - 1 && widget.lines > 1 ? 0.6 : 1,
            child: Container(
              height: 12,
              decoration: BoxDecoration(
                color: widget.base,
                borderRadius: const BorderRadius.all(Radius.circular(6)),
              ),
            ),
          ),
        ],
      ],
    );
    final c = _c;
    if (c == null) return Semantics(excludeSemantics: true, child: bars);
    return Semantics(
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: c,
        child: bars,
        builder: (context, child) {
          final x = -1.0 + 3.0 * c.value; // linear sweep
          return ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (rect) => LinearGradient(
              begin: Alignment(x - 1, 0),
              end: Alignment(x, 0),
              colors: [
                widget.base,
                Color.lerp(widget.base, Colors.white, 0.6)!,
                widget.base,
              ],
              stops: const [0.0, 0.5, 1.0],
            ).createShader(rect),
            child: child,
          );
        },
      ),
    );
  }
}

/// A loading state: with the flag on, [cards] skeleton cards (the
/// [SkeletonLines] sweep, static under reduce motion); flag off, [fallback]
/// exactly as before.
class PolishedLoading extends StatelessWidget {
  final Widget fallback;
  final int cards;
  const PolishedLoading({super.key, required this.fallback, this.cards = 3});

  @override
  Widget build(BuildContext context) {
    if (!MotionPolish.flagOn) return fallback;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      label: MaterialLocalizations.of(context).refreshIndicatorSemanticLabel,
      child: Column(
        key: const ValueKey('skeleton-loading'),
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < cards; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SkeletonLines(
                base: dark ? const Color(0xFF2E3833) : const Color(0xFFE3E8E1),
              ),
            ),
        ],
      ),
    );
  }
}

/// A rare, confirmed success (the server said the consultation is
/// completed): with the flag on, a [SuccessCheck] pops in over the screen
/// for [hold], ignoring touches, then goes. Flag off: nothing (the caller's
/// own message stays the feedback).
void showSuccessMoment(BuildContext context,
    {required Color color, Duration hold = const Duration(milliseconds: 1100)}) {
  if (!MotionPolish.flagOn) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  final entry = OverlayEntry(
    builder: (_) => IgnorePointer(
      child: Center(
        child: SuccessMoment(
          key: const ValueKey('success-moment'),
          child: SuccessCheck(size: 72, color: color),
        ),
      ),
    ),
  );
  overlay.insert(entry);
  Future<void>.delayed(hold, () {
    if (entry.mounted) entry.remove();
  });
}
