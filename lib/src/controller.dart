import 'dart:async';

import 'package:flutter/animation.dart';
import 'package:lottie/lottie.dart' show LottieComposition;

/// Plays named segments (Lottie markers) of a [MotionLottie].
///
/// Methods that return a future wait for the animation to load. [seek] and
/// [jumpTo] do nothing until it has.
class MotionController {
  AnimationController? _animation;
  LottieComposition? _composition;
  Completer<void> _ready = Completer<void>();

  /// Completes once the animation is loaded and attached.
  Future<void> get ready => _ready.future;

  bool get isReady => _composition != null;

  /// Current playhead, 0..1 over the whole file.
  double get progress => _animation?.value ?? 0;

  /// Whether a segment is currently playing.
  bool get isAnimating => _animation?.isAnimating ?? false;

  void attach(AnimationController animation, LottieComposition composition) {
    _animation = animation;
    _composition = composition;
    if (!_ready.isCompleted) _ready.complete();
  }

  void detach() {
    _animation = null;
    _composition = null;
    _ready = Completer<void>();
  }

  /// The segment [name] as start/end progress, clamped to 0..1 (marker
  /// maths can land a hair outside the range on the last frame).
  ({double start, double end}) marker(String name) {
    final m =
        _composition!.getMarker(name) ?? (throw ArgumentError.value(name, 'name', 'No such marker in this animation'));
    return (start: m.start.clamp(0.0, 1.0), end: m.end.clamp(0.0, 1.0));
  }

  Duration _span(double from, double to) => _composition!.duration * (to - from).abs();

  /// Plays [name] from its start to its end. With [instant], jumps to the end
  /// (use for reduced motion). Completes when the segment finishes; does not
  /// throw if another call interrupts it.
  Future<void> play(String name, {bool instant = false}) async {
    await ready;
    final animation = _animation;
    if (animation == null) return;
    final m = marker(name);
    if (instant) {
      animation.stop();
      animation.value = m.end;
      return;
    }
    animation.value = m.start;
    await _run(animation.animateTo(m.end, duration: _span(m.start, m.end)));
  }

  /// Repeats [name] until another call takes over.
  Future<void> loop(String name) async {
    await ready;
    final m = marker(name);
    unawaited(_run(_animation?.repeat(min: m.start, max: m.end, period: _span(m.start, m.end))));
  }

  /// Shows [name] at [t] (0..1 through the segment) without playing.
  void seek(String name, double t) {
    final animation = _animation;
    if (animation == null) return;
    final m = marker(name);
    animation.stop();
    animation.value = m.start + (m.end - m.start) * t.clamp(0.0, 1.0);
  }

  /// Glides to [t] (0..1 through segment [name]) over [duration].
  Future<void> scrub(String name, double t, {Duration duration = const Duration(milliseconds: 260)}) async {
    await ready;
    final animation = _animation;
    if (animation == null) return;
    final m = marker(name);
    await _run(
      animation.animateTo(
        m.start + (m.end - m.start) * t.clamp(0.0, 1.0),
        duration: duration,
        curve: Curves.easeOutCubic,
      ),
    );
  }

  /// Jumps to [progress] (0..1 over the whole file) without playing.
  void jumpTo(double progress) {
    _animation
      ?..stop()
      ..value = progress.clamp(0.0, 1.0);
  }

  /// Lets the looping segment [loopName] reach its end, then plays [next].
  /// Use it to leave a loop without a visible jump.
  Future<void> finishLoopThen(String loopName, String next, {bool instant = false}) async {
    await ready;
    final animation = _animation;
    if (animation == null) return;
    final m = marker(loopName);
    if (!instant && animation.value >= m.start && animation.value < m.end) {
      await _run(animation.animateTo(m.end, duration: _span(animation.value, m.end)));
    }
    await play(next, instant: instant);
  }

  static Future<void> _run(TickerFuture? future) async {
    if (future == null) return;
    try {
      await future.orCancel;
    } on TickerCanceled {
      // Interrupted by a newer request.
    }
  }
}
