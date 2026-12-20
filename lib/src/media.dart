import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import 'assets.dart';
import 'controller.dart';
import 'effects.dart';
import 'haptics.dart';
import 'labels.dart';
import 'motion_lottie.dart';
import 'widgets.dart';

/// A round play button whose glyph morphs between play and pause.
class MotionPlayPauseButton extends StatelessWidget {
  const MotionPlayPauseButton({super.key, required this.playing, required this.onChanged, this.size = 56});

  final bool playing;
  final ValueChanged<bool>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onChanged != null,
    label: playing ? MotionLabels.of(context).pause : MotionLabels.of(context).play,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onChanged == null
          ? null
          : () {
              MotionFeedback.fire(context, MotionMoment.tap);
              onChanged!(!playing);
            },
      child: MotionStateIcon(
        asset: MotionAsset.playPause,
        value: playing,
        onMarker: 'pause',
        offMarker: 'play',
        size: size * 72 / 60,
      ),
    ),
  );
}

/// Waveform bars for a voice note. Bars grow in when first shown, the played
/// part takes the accent colour, and tapping or dragging seeks.
class MotionWaveform extends StatefulWidget {
  const MotionWaveform({
    super.key,
    required this.samples,
    this.progress = 0,
    this.onSeek,
    this.height = 36,
    this.barWidth = 3,
    this.gap = 2,
    this.color,
    this.trackColor,
  });

  /// Peak levels, 0..1, one per bar.
  final List<double> samples;
  final double progress;
  final ValueChanged<double>? onSeek;
  final double height, barWidth, gap;
  final Color? color, trackColor;

  @override
  State<MotionWaveform> createState() => _MotionWaveformState();
}

class _MotionWaveformState extends State<MotionWaveform> with SingleTickerProviderStateMixin {
  late final _grow = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    isMotionReduced(context) ? _grow.value = 1 : _grow.forward();
  }

  @override
  void dispose() {
    _grow.dispose();
    super.dispose();
  }

  void _seek(Offset local) {
    final width = widget.samples.length * (widget.barWidth + widget.gap) - widget.gap;
    widget.onSeek?.call((local.dx / width).clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final width = widget.samples.length * (widget.barWidth + widget.gap) - widget.gap;
    return Semantics(
      slider: true,
      label: MotionLabels.of(context).voiceNote,
      value: '${(widget.progress * 100).round()}%',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onSeek == null ? null : (d) => _seek(d.localPosition),
        onHorizontalDragUpdate: widget.onSeek == null ? null : (d) => _seek(d.localPosition),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: widget.progress.clamp(0, 1)),
          duration: const Duration(milliseconds: 180),
          builder: (context, progress, _) => AnimatedBuilder(
            animation: _grow,
            builder: (context, _) => CustomPaint(
              size: Size(width, widget.height),
              painter: _WavePainter(
                samples: widget.samples,
                progress: progress,
                grow: _grow.value,
                barWidth: widget.barWidth,
                gap: widget.gap,
                color: widget.color ?? scheme.primary,
                track: widget.trackColor ?? scheme.outlineVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({
    required this.samples,
    required this.progress,
    required this.grow,
    required this.barWidth,
    required this.gap,
    required this.color,
    required this.track,
  });

  final List<double> samples;
  final double progress, grow, barWidth, gap;
  final Color color, track;

  @override
  void paint(Canvas canvas, Size size) {
    final n = samples.length;
    final played = Paint()..color = color;
    final rest = Paint()..color = track;
    for (var i = 0; i < n; i++) {
      final start = i / n * .5;
      final g = Curves.easeOutBack.transform(((grow - start) / .5).clamp(0.0, 1.0));
      final h = math.max(barWidth, samples[i].clamp(0.0, 1.0) * size.height) * g;
      final x = i * (barWidth + gap);
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, (size.height - h) / 2, barWidth, h),
        Radius.circular(barWidth / 2),
      );
      canvas.drawRRect(r, (i + .5) / n <= progress ? played : rest);
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.progress != progress || old.grow != grow || old.color != color || old.samples != samples;
}

/// Tap to record: the mic disc turns red and pulses, tap again to stop.
class MotionRecordButton extends StatefulWidget {
  const MotionRecordButton({super.key, this.onStart, this.onStop, this.size = 72});

  final VoidCallback? onStart, onStop;
  final double size;

  @override
  State<MotionRecordButton> createState() => _MotionRecordButtonState();
}

class _MotionRecordButtonState extends State<MotionRecordButton> {
  final _controller = MotionController();
  bool _recording = false;

  Future<void> _toggle() async {
    final instant = isMotionReduced(context);
    setState(() => _recording = !_recording);
    if (_recording) {
      MotionFeedback.fire(context, MotionMoment.recordStart);
      widget.onStart?.call();
      await _controller.play('start', instant: instant);
      if (_recording && mounted && !instant) _controller.loop('loop');
    } else {
      MotionFeedback.fire(context, MotionMoment.recordStop);
      widget.onStop?.call();
      instant ? await _controller.play('stop', instant: true) : await _controller.finishLoopThen('loop', 'stop');
    }
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    toggled: _recording,
    label: _recording ? MotionLabels.of(context).stopRecording : MotionLabels.of(context).recordVoiceNote,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggle,
      child: MotionLottie(
        MotionAsset.record,
        controller: _controller,
        size: widget.size * 120 / 84,
        initialMarker: 'stop',
        initialAtEnd: true,
      ),
    ),
  );
}

/// A photo (any widget) that opens full screen with a shared-element
/// flight. Pinch or double-tap to zoom, drag down to dismiss.
class MotionPhoto extends StatelessWidget {
  const MotionPhoto({
    super.key,
    required this.tag,
    required this.child,
    this.borderRadius = 16,
    this.semanticLabel = 'Photo',
  });

  final Object tag;
  final Widget child;
  final double borderRadius;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    image: true,
    label: semanticLabel,
    child: GestureDetector(
      onTap: () {
        MotionFeedback.fire(context, MotionMoment.tap);
        final closeLabel = MotionLabels.of(context).close;
        Navigator.of(context).push(
          PageRouteBuilder<void>(
            opaque: false,
            transitionDuration: const Duration(milliseconds: 380),
            reverseTransitionDuration: const Duration(milliseconds: 300),
            pageBuilder: (context, animation, _) => _PhotoViewer(
              closeLabel: closeLabel,
              tag: tag,
              animation: animation,
              radius: borderRadius,
              child: child,
            ),
          ),
        );
      },
      child: Hero(
        tag: tag,
        child: ClipRRect(borderRadius: BorderRadius.circular(borderRadius), child: child),
      ),
    ),
  );
}

class _PhotoViewer extends StatefulWidget {
  const _PhotoViewer({
    required this.closeLabel,
    required this.tag,
    required this.animation,
    required this.radius,
    required this.child,
  });

  final String closeLabel;
  final Object tag;
  final Animation<double> animation;
  final double radius;
  final Widget child;

  @override
  State<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<_PhotoViewer> with TickerProviderStateMixin {
  final _zoom = TransformationController();
  late final AnimationController _back = AnimationController.unbounded(vsync: this)
    ..addListener(() => setState(() => _drag = _back.value));
  double _drag = 0;
  Offset _tapAt = Offset.zero;
  Matrix4Tween? _zoomTween;
  late final AnimationController _zoomAnim =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 280))..addListener(
        () => _zoom.value = _zoomTween!.evaluate(CurvedAnimation(parent: _zoomAnim, curve: Curves.easeOutCubic)),
      );

  bool get _zoomed => _zoom.value.getMaxScaleOnAxis() > 1.01;

  @override
  void dispose() {
    _zoom.dispose();
    _back.dispose();
    _zoomAnim.dispose();
    super.dispose();
  }

  void _toggleZoom() {
    final target = _zoomed
        ? Matrix4.identity()
        : (Matrix4.identity()
            ..translateByDouble(-_tapAt.dx * 1.5, -_tapAt.dy * 1.5, 0, 1)
            ..scaleByDouble(2.5, 2.5, 1, 1));
    _zoomTween = Matrix4Tween(begin: _zoom.value, end: target);
    _zoomAnim.forward(from: 0);
  }

  void _end(double velocity) {
    if (_drag.abs() > 120 || velocity.abs() > 900) {
      Navigator.of(context).pop();
    } else {
      _back.value = _drag;
      _back.animateWith(
        SpringSimulation(const SpringDescription(mass: 1, stiffness: 400, damping: 28), _drag, 0, velocity),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dragFade = (1 - _drag.abs() / 360).clamp(0.0, 1.0);
    return AnimatedBuilder(
      animation: widget.animation,
      builder: (context, child) => ColoredBox(
        color: Colors.black.withValues(alpha: widget.animation.value * dragFade),
        child: child,
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onDoubleTapDown: (d) => _tapAt = d.localPosition,
              onDoubleTap: _toggleZoom,
              child: InteractiveViewer(
                transformationController: _zoom,
                minScale: 1,
                maxScale: 4,
                panEnabled: true,
                onInteractionUpdate: (d) {
                  if (!_zoomed && d.pointerCount == 1) setState(() => _drag += d.focalPointDelta.dy);
                },
                onInteractionEnd: (d) {
                  if (!_zoomed) _end(d.velocity.pixelsPerSecond.dy);
                },
                child: Center(
                  child: Transform.translate(
                    offset: Offset(0, _drag),
                    child: Transform.scale(
                      scale: 1 - math.min(_drag.abs() / 1200, .2),
                      child: Hero(
                        tag: widget.tag,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(widget.radius * (1 - dragFade)),
                          child: widget.child,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 8,
            left: 8,
            child: FadeTransition(
              opacity: widget.animation,
              child: IconButton.filledTonal(
                tooltip: widget.closeLabel,
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
