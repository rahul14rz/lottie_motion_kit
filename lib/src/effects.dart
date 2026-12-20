import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import 'haptics.dart';

/// Whether the user asked the system to reduce or remove motion.
///
/// iOS Reduce Motion only sets `reduceMotion`, which [MediaQuery] exposes from
/// Flutter 3.50, so it is read from the view while the kit supports 3.47.
bool isMotionReduced(BuildContext context) =>
    (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
    (View.maybeOf(context)?.platformDispatcher.accessibilityFeatures.reduceMotion ?? false);

/// A damped spring as a [Curve], for routes and implicit animations.
/// [seconds] is how much of the spring the curve covers, so match the
/// animation's duration to it.
class MotionSpringCurve extends Curve {
  const MotionSpringCurve({this.stiffness = 380, this.damping = 26, this.seconds = .6});

  /// Settles with a small overshoot. Sheets, dialogs, menus.
  static const snappy = MotionSpringCurve();

  /// Overshoots visibly. Badges, buttons appearing.
  static const bouncy = MotionSpringCurve(stiffness: 300, damping: 15, seconds: .75);

  final double stiffness, damping, seconds;

  @override
  double transformInternal(double t) =>
      SpringSimulation(SpringDescription(mass: 1, stiffness: stiffness, damping: damping), 0, 1, 0).x(t * seconds);
}

/// Shakes its child sideways whenever [trigger] changes to a new non-null
/// value, e.g. an error message or a failed-attempt counter.
class MotionShake extends StatefulWidget {
  const MotionShake({super.key, required this.trigger, required this.child, this.distance = 10, this.haptic = true});

  final Object? trigger;
  final Widget child;
  final double distance;

  /// Fires [MotionMoment.error] with the shake.
  final bool haptic;

  @override
  State<MotionShake> createState() => _MotionShakeState();
}

class _MotionShakeState extends State<MotionShake> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 480));

  @override
  void didUpdateWidget(MotionShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != null && widget.trigger != oldWidget.trigger) {
      if (widget.haptic) MotionFeedback.fire(context, MotionMoment.error);
      if (!isMotionReduced(context)) _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) {
      final t = _c.value;
      return Transform.translate(
        offset: Offset(math.sin(t * math.pi * 7) * (1 - t) * widget.distance, 0),
        child: child,
      );
    },
    child: widget.child,
  );
}

/// Scales its child down while pressed and springs back on release.
class MotionPressable extends StatefulWidget {
  const MotionPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = .95,
    this.moment = MotionMoment.tap,
  });

  final Widget child;
  final VoidCallback? onTap, onLongPress;
  final double scale;

  /// Fired on tap. Null for none.
  final MotionMoment? moment;

  @override
  State<MotionPressable> createState() => _MotionPressableState();
}

class _MotionPressableState extends State<MotionPressable> with SingleTickerProviderStateMixin {
  late final _c = AnimationController.unbounded(vsync: this, value: 1);

  void _down() {
    if (!isMotionReduced(context)) {
      _c.animateTo(widget.scale, duration: const Duration(milliseconds: 90), curve: Curves.easeOut);
    }
  }

  void _up() =>
      _c.animateWith(SpringSimulation(const SpringDescription(mass: 1, stiffness: 520, damping: 20), _c.value, 1, 0));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _down() : null,
      onTapUp: enabled ? (_) => _up() : null,
      onTapCancel: enabled ? _up : null,
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.moment case final moment?) MotionFeedback.fire(context, moment);
              widget.onTap!();
            },
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              _up();
              widget.onLongPress!();
            },
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) => Transform.scale(scale: _c.value, child: child),
        child: widget.child,
      ),
    );
  }
}

/// Fades and slides its child in once, after [delay]. With [animate] false
/// it shows the child at rest, so list items keep a stable tree.
class MotionEntrance extends StatefulWidget {
  const MotionEntrance({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = const Offset(0, 24),
    this.duration = const Duration(milliseconds: 520),
    this.animate = true,
  });

  final Widget child;
  final Duration delay, duration;
  final Offset offset;
  final bool animate;

  @override
  State<MotionEntrance> createState() => _MotionEntranceState();
}

class _MotionEntranceState extends State<MotionEntrance> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: widget.delay + widget.duration);
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Interval(
      widget.delay.inMicroseconds / (widget.delay + widget.duration).inMicroseconds,
      1,
      curve: Curves.easeOutCubic,
    ),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!widget.animate || isMotionReduced(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _t,
    builder: (context, child) => Opacity(
      opacity: _t.value,
      alwaysIncludeSemantics: true, // content is there; only its entrance is delayed
      child: Transform.translate(offset: widget.offset * (1 - _t.value), child: child),
    ),
    child: widget.child,
  );
}
