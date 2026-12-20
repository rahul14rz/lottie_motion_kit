import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'assets.dart';
import 'controller.dart';
import 'effects.dart';
import 'haptics.dart';
import 'labels.dart';
import 'motion_lottie.dart';
import 'palette.dart';

enum _Phase { idle, pulling, refreshing, finishing }

/// Pull-to-refresh for any vertical scrollable [child].
///
/// The indicator follows the finger, spins while [onRefresh] runs, then
/// draws a check, or a red cross with a shake if [onRefresh] throws. Works with clamping (Android) and
/// bouncing (iOS) scroll physics; the child must be scrollable even when
/// short, e.g. `physics: AlwaysScrollableScrollPhysics()`.
class MotionRefresh extends StatefulWidget {
  const MotionRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.triggerDistance = 88,
    this.indicatorSize = 44,
    this.displacement = 20,
  });

  final Future<void> Function() onRefresh;
  final Widget child;

  /// Pull distance that arms a refresh.
  final double triggerDistance;
  final double indicatorSize;

  /// Resting distance of the indicator from the top while refreshing.
  final double displacement;

  @override
  State<MotionRefresh> createState() => _MotionRefreshState();
}

class _MotionRefreshState extends State<MotionRefresh> with SingleTickerProviderStateMixin {
  final _indicator = MotionController();
  late final _reveal = AnimationController(vsync: this, upperBound: 1.5);
  _Phase _phase = _Phase.idle;
  double _drag = 0;
  bool _armed = false;

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    if (_phase == _Phase.refreshing || _phase == _Phase.finishing) return false;
    final atTop = n.metrics.pixels <= n.metrics.minScrollExtent;

    switch (n) {
      case ScrollStartNotification(dragDetails: _?) when atTop:
        _phase = _Phase.pulling;
        _drag = 0;
      case OverscrollNotification(dragDetails: _?) when _phase == _Phase.pulling:
        _drag = math.max(0, _drag - n.overscroll); // clamping physics
        _update();
      case ScrollUpdateNotification(dragDetails: _?) when _phase == _Phase.pulling:
        if (n.metrics.pixels < n.metrics.minScrollExtent) {
          _drag = n.metrics.minScrollExtent - n.metrics.pixels; // bouncing physics
        } else if (_drag > 0) {
          _drag = math.max(0, _drag - (n.scrollDelta ?? 0));
        } else {
          _phase = _Phase.idle;
        }
        _update();
      case ScrollUpdateNotification() || ScrollEndNotification() when _phase == _Phase.pulling:
        _release();
      default:
        break;
    }
    return false;
  }

  void _update() {
    final t = _drag / widget.triggerDistance;
    _reveal.value = t <= 1 ? t : 1 + (1 - 1 / (1 + (t - 1))) * .5; // rubber band past the trigger
    _indicator.seek('pull', t);
    final armed = t >= 1;
    if (armed && !_armed) MotionFeedback.fire(context, MotionMoment.tick);
    _armed = armed;
  }

  void _release() {
    if (_armed) {
      unawaited(_refresh());
    } else {
      _phase = _Phase.idle;
      _reveal.animateTo(0, duration: const Duration(milliseconds: 200), curve: Curves.easeOutCubic);
    }
    _armed = false;
    _drag = 0;
  }

  Future<void> _refresh() async {
    setState(() => _phase = _Phase.refreshing);
    MotionFeedback.fire(context, MotionMoment.select);
    final instant = isMotionReduced(context);
    unawaited(_reveal.animateTo(1, duration: const Duration(milliseconds: 320), curve: Curves.easeOutBack));
    var succeeded = false;
    var finished = false;
    final work = Future.sync(widget.onRefresh)
        .then((_) => succeeded = true)
        .catchError((Object error, StackTrace stack) {
          FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack, library: 'lottie_motion_kit'));
          return false;
        })
        .whenComplete(() => finished = true);

    await _indicator.play('release', instant: instant);
    if (!finished && !instant) unawaited(_indicator.loop('refreshing'));
    await work;
    if (!mounted) return;
    setState(() => _phase = _Phase.finishing);
    MotionFeedback.fire(context, succeeded ? MotionMoment.success : MotionMoment.error);
    await _indicator.finishLoopThen('refreshing', succeeded ? 'done' : 'failed', instant: instant);
    await Future<void>.delayed(Duration(milliseconds: succeeded ? 280 : 700));
    if (!mounted) return;
    try {
      await _reveal.animateTo(0, duration: const Duration(milliseconds: 240), curve: Curves.easeInCubic).orCancel;
    } on TickerCanceled {
      return;
    }
    if (!mounted) return;
    _indicator.seek('pull', 0);
    setState(() => _phase = _Phase.idle);
  }

  @override
  Widget build(BuildContext context) {
    final palette = MotionPalette.of(context);
    final size = widget.indicatorSize;
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(onNotification: _onScroll, child: widget.child),
        AnimatedBuilder(
          animation: _reveal,
          builder: (context, bubble) {
            final v = _reveal.value;
            return Positioned(
              top: -size + v * (widget.displacement + size),
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Visibility(
                  visible: v > 0,
                  maintainState: true,
                  maintainAnimation: true,
                  child: Opacity(opacity: v.clamp(0.0, 1.0), child: bubble),
                ),
              ),
            );
          },
          child: Center(
            child: Semantics(
              liveRegion: true,
              label: _phase == _Phase.refreshing ? MotionLabels.of(context).refreshing : null,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: palette.paper,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: palette.shadow.withValues(alpha: .10), blurRadius: 18, offset: const Offset(0, 6)),
                    BoxShadow(color: palette.shadow.withValues(alpha: .06), blurRadius: 3, offset: const Offset(0, 1)),
                  ],
                ),
                alignment: Alignment.center,
                child: MotionLottie(MotionAsset.pullRefresh, controller: _indicator, size: size * .78),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
