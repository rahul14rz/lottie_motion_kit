import 'package:material_ui/material_ui.dart';

import 'assets.dart';
import 'controller.dart';
import 'effects.dart';
import 'haptics.dart';
import 'labels.dart';
import 'motion_lottie.dart';
import 'numbers.dart';

/// A − count + stepper. The count rolls, and pushing past [min] or [max]
/// shakes it.
class MotionQuantity extends StatefulWidget {
  const MotionQuantity({super.key, required this.value, required this.onChanged, this.min = 1, this.max = 99});

  final int value, min, max;
  final ValueChanged<int> onChanged;

  @override
  State<MotionQuantity> createState() => _MotionQuantityState();
}

class _MotionQuantityState extends State<MotionQuantity> {
  int _limitHits = 0;

  void _step(int by) {
    final next = widget.value + by;
    if (next < widget.min || next > widget.max) {
      MotionFeedback.fire(context, MotionMoment.warning);
      setState(() => _limitHits++);
      return;
    }
    MotionFeedback.fire(context, MotionMoment.tick);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget button(IconData icon, String label, int by, bool enabled) => Semantics(
      button: true,
      label: label,
      child: MotionPressable(
        scale: .85,
        moment: null,
        onTap: () => _step(by),
        child: SizedBox.square(
          dimension: 44,
          child: Icon(icon, size: 20, color: enabled ? scheme.onSurface : scheme.onSurface.withValues(alpha: .35)),
        ),
      ),
    );
    return MotionShake(
      trigger: _limitHits == 0 ? null : _limitHits,
      haptic: false,
      distance: 6,
      child: Container(
        decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(24)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            button(Icons.remove_rounded, 'Decrease', -1, widget.value > widget.min),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 28),
              child: Center(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(widget.value),
                  tween: Tween(begin: 1.25, end: 1),
                  duration: const Duration(milliseconds: 420),
                  curve: MotionSpringCurve.bouncy,
                  builder: (context, s, child) => Transform.scale(scale: s, child: child),
                  child: MotionCounter(
                    value: widget.value,
                    duration: const Duration(milliseconds: 360),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
            button(Icons.add_rounded, 'Increase', 1, widget.value < widget.max),
          ],
        ),
      ),
    );
  }
}

/// Runs [pay] as soon as it's shown: the card shimmers while processing,
/// then turns into a check or shakes with a declined badge. Give it a new
/// key to retry.
class MotionPayment extends StatefulWidget {
  const MotionPayment({
    super.key,
    required this.pay,
    this.onDone,
    this.size = 200,
    this.processingLabel = 'Processing payment…',
    this.successLabel = 'Payment complete',
    this.declinedLabel = 'Card declined',
  });

  /// Returns whether the payment went through. Throwing counts as declined.
  final Future<bool> Function() pay;
  final ValueChanged<bool>? onDone;
  final double size;
  final String processingLabel, successLabel, declinedLabel;

  @override
  State<MotionPayment> createState() => _MotionPaymentState();
}

class _MotionPaymentState extends State<MotionPayment> {
  final _controller = MotionController();
  bool? _ok;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _run();
  }

  Future<void> _run() async {
    final instant = isMotionReduced(context);
    if (!instant) _controller.loop('processing');
    bool ok;
    try {
      ok = await widget.pay();
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    setState(() => _ok = ok);
    MotionFeedback.fire(context, ok ? MotionMoment.success : MotionMoment.error);
    final next = ok ? 'success' : 'declined';
    instant ? await _controller.play(next, instant: true) : await _controller.finishLoopThen('processing', next);
    if (mounted) widget.onDone?.call(ok);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final label = switch (_ok) {
      null => widget.processingLabel,
      true => widget.successLabel,
      false => widget.declinedLabel,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MotionLottie(MotionAsset.payment, controller: _controller, size: widget.size),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, .4), end: Offset.zero).animate(a),
              child: child,
            ),
          ),
          child: Semantics(
            key: ValueKey(label),
            liveRegion: true,
            child: Text(label, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}

/// One stop on a [MotionOrderTimeline].
@immutable
class MotionTimelineStep {
  const MotionTimelineStep(this.title, [this.subtitle]);

  final String title;
  final String? subtitle;
}

/// Order tracking: the rail fills down to the [current] step, finished
/// stops pop a check and the current one pulses.
class MotionOrderTimeline extends StatelessWidget {
  const MotionOrderTimeline({super.key, required this.steps, required this.current});

  final List<MotionTimelineStep> steps;
  final int current;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        for (final (i, step) in steps.indexed)
          MotionEntrance(
            delay: Duration(milliseconds: 70 * i),
            offset: const Offset(16, 0),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 32,
                    child: Column(
                      children: [
                        _TimelineDot(done: i < current, active: i == current),
                        if (i < steps.length - 1)
                          Expanded(
                            child: Container(
                              width: 3,
                              margin: const EdgeInsets.symmetric(vertical: 2),
                              color: scheme.outlineVariant,
                              alignment: Alignment.topCenter,
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(end: i < current ? 1 : 0),
                                duration: const Duration(milliseconds: 520),
                                curve: Curves.easeInOutCubic,
                                // Painted, not a FractionallySizedBox: at 0 its intrinsic height is infinite.
                                builder: (context, f, _) =>
                                    CustomPaint(size: Size.infinite, painter: _LineFill(f, scheme.primary)),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 22, top: 3),
                      child: Semantics(
                        label: MotionLabels.of(context).timelineStep(
                          step.title,
                          i < current
                              ? MotionStepState.done
                              : i == current
                              ? MotionStepState.current
                              : MotionStepState.upcoming,
                        ),
                        child: ExcludeSemantics(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 250),
                                style: text.titleSmall!.copyWith(
                                  color: i <= current ? scheme.onSurface : scheme.onSurfaceVariant,
                                  fontWeight: i == current ? FontWeight.w800 : FontWeight.w600,
                                ),
                                child: Text(step.title),
                              ),
                              if (step.subtitle case final sub?)
                                Text(sub, style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _LineFill extends CustomPainter {
  _LineFill(this.fraction, this.color);

  final double fraction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawRect(Offset.zero & Size(size.width, size.height * fraction), Paint()..color = color);

  @override
  bool shouldRepaint(_LineFill old) => old.fraction != fraction || old.color != color;
}

class _TimelineDot extends StatefulWidget {
  const _TimelineDot({required this.done, required this.active});

  final bool done, active;

  @override
  State<_TimelineDot> createState() => _TimelineDotState();
}

class _TimelineDotState extends State<_TimelineDot> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_TimelineDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (widget.active && !isMotionReduced(context)) {
      if (!_pulse.isAnimating) _pulse.repeat();
    } else {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: 28,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (widget.active)
            AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) => Container(
                width: 16 + 22 * _pulse.value,
                height: 16 + 22 * _pulse.value,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.primary.withValues(alpha: .35 * (1 - _pulse.value)),
                ),
              ),
            ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 320),
            width: widget.done ? 24 : 18,
            height: widget.done ? 24 : 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.done || widget.active ? scheme.primary : scheme.surface,
              border: Border.all(
                color: widget.done || widget.active ? scheme.primary : scheme.outlineVariant,
                width: 2.5,
              ),
            ),
            alignment: Alignment.center,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 460),
              switchInCurve: MotionSpringCurve.bouncy,
              transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
              child: widget.done
                  ? Icon(Icons.check_rounded, key: const ValueKey('done'), size: 15, color: scheme.onPrimary)
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}
