import 'dart:async';

import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import 'effects.dart';
import 'assets.dart';
import 'controller.dart';
import 'haptics.dart';
import 'labels.dart';
import 'motion_lottie.dart';

/// A determinate ring with a download arrow. Set [progress] from 0 to 1;
/// at 1 it fills and draws a check, then calls [onComplete].
class MotionProgress extends StatefulWidget {
  const MotionProgress({
    super.key,
    required this.progress,
    this.size = 64,
    this.onComplete,
    this.semanticLabel = 'Download',
  });

  final double progress;
  final double size;
  final VoidCallback? onComplete;
  final String semanticLabel;

  @override
  State<MotionProgress> createState() => _MotionProgressState();
}

class _MotionProgressState extends State<MotionProgress> {
  final _controller = MotionController();
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _controller.ready.then((_) => _sync(animate: false));
  }

  @override
  void didUpdateWidget(MotionProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.progress != oldWidget.progress) _sync(animate: true);
  }

  Future<void> _sync({required bool animate}) async {
    if (!mounted) return;
    final p = widget.progress.clamp(0.0, 1.0);
    final instant = isMotionReduced(context);
    if (p < 1) {
      _completed = false;
      animate && !instant ? await _controller.scrub('progress', p) : _controller.seek('progress', p);
    } else if (!_completed) {
      _completed = true;
      if (!instant) await _controller.scrub('progress', 1, duration: const Duration(milliseconds: 160));
      if (!mounted) return;
      MotionFeedback.fire(context, MotionMoment.success);
      await _controller.play('complete', instant: instant);
      widget.onComplete?.call();
    }
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.semanticLabel,
    value: widget.progress >= 1 ? MotionLabels.of(context).complete : '${(widget.progress * 100).round()}%',
    child: MotionLottie(MotionAsset.progress, controller: _controller, size: widget.size),
  );
}

enum MotionToastKind {
  success(MotionAsset.success, 'play'),
  error(MotionAsset.error, 'play'),
  copied(MotionAsset.copied, 'copy'),
  offline(MotionAsset.offline, null),

  /// Text only, e.g. "Deleted · Undo".
  plain(null, null);

  const MotionToastKind(this.asset, this.marker);
  final MotionAsset? asset;
  final String? marker;
}

/// A short message that drops in from the top on a spring, plays its icon,
/// and leaves after [duration]. Swipe up to dismiss early.
abstract final class MotionToast {
  static OverlayEntry? _current;

  /// With [actionLabel] and [onAction] the toast gets a button (Undo) and
  /// stays a little longer.
  static void show(
    BuildContext context,
    String message, {
    MotionToastKind kind = MotionToastKind.success,
    Duration? duration,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final action = actionLabel != null && onAction != null ? (actionLabel, onAction) : null;
    _current?.remove();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _Toast(
        message: message,
        kind: kind,
        duration: duration ?? Duration(milliseconds: action == null ? 2600 : 4200),
        action: action,
        onGone: () {
          if (_current == entry) _current = null;
          entry.remove();
        },
      ),
    );
    _current = entry;
    final overlay = Navigator.maybeOf(context, rootNavigator: true)?.overlay ?? Overlay.of(context, rootOverlay: true);
    overlay.insert(entry);
    MotionFeedback.fire(context, kind == MotionToastKind.error ? MotionMoment.error : MotionMoment.pop);
  }
}

class _Toast extends StatefulWidget {
  const _Toast({
    required this.message,
    required this.kind,
    required this.duration,
    required this.action,
    required this.onGone,
  });

  final String message;
  final (String, VoidCallback)? action;
  final MotionToastKind kind;
  final Duration duration;
  final VoidCallback onGone;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final _c = AnimationController.unbounded(vsync: this);
  Timer? _timer;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _c.animateWith(SpringSimulation(const SpringDescription(mass: 1, stiffness: 380, damping: 26), 0, 1, 0));
    _timer = Timer(widget.duration, _leave);
  }

  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    _timer?.cancel();
    await _c.animateTo(0, duration: const Duration(milliseconds: 220), curve: Curves.easeInCubic);
    widget.onGone();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final kind = widget.kind;
    return Positioned(
      left: 16,
      right: 16,
      top: MediaQuery.paddingOf(context).top + 8,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, toast) => Transform.translate(
          offset: Offset(0, (1 - _c.value) * -120),
          child: Opacity(opacity: _c.value.clamp(0.0, 1.0), child: toast),
        ),
        child: GestureDetector(
          onVerticalDragEnd: (d) {
            if ((d.primaryVelocity ?? 0) < -200) _leave();
          },
          onTap: _leave,
          child: Semantics(
            liveRegion: true,
            container: true,
            child: Align(
              alignment: Alignment.topCenter,
              child: Material(
                color: scheme.inverseSurface,
                elevation: 6,
                shadowColor: Colors.black54,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(kind.asset == null ? 18 : 6, 6, widget.action == null ? 18 : 6, 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (kind.asset case final asset?)
                        SizedBox(
                          width: 40,
                          height: 40,
                          child: OverflowBox(
                            maxWidth: kind == MotionToastKind.copied ? 48 : 60,
                            maxHeight: kind == MotionToastKind.copied ? 48 : 60,
                            child: MotionLottie(
                              asset,
                              autoplay: kind.marker,
                              loop: kind.marker == null ? 'loop' : null,
                              size: kind == MotionToastKind.copied ? 48 : 60,
                            ),
                          ),
                        ),
                      if (kind.asset != null) const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          widget.message,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: scheme.onInverseSurface, fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (widget.action case (final label, final onAction))
                        TextButton(
                          onPressed: () {
                            MotionFeedback.fire(context, MotionMoment.tap);
                            onAction();
                            _leave();
                          },
                          child: Text(
                            label,
                            style: TextStyle(color: scheme.inversePrimary, fontWeight: FontWeight.w700),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
