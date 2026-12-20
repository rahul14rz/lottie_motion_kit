import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FontFeature, PathMetric;

import 'package:material_ui/material_ui.dart';

import 'assets.dart';
import 'controller.dart';
import 'effects.dart';
import 'haptics.dart';
import 'labels.dart';
import 'motion_lottie.dart';

/// A number whose digits roll like an odometer when [value] changes. Each
/// column rolls forward through its digits, so 199 → 200 turns over cleanly.
class MotionCounter extends StatelessWidget {
  const MotionCounter({
    super.key,
    required this.value,
    this.style,
    this.fractionDigits = 0,
    this.minDigits = 1,
    this.separator = ',',
    this.prefix = '',
    this.suffix = '',
    this.duration = const Duration(milliseconds: 800),
  });

  final num value;
  final TextStyle? style;
  final int fractionDigits;

  /// Pads the whole part with zeros, e.g. 2 for "07".
  final int minDigits;

  /// Thousands separator; empty for none.
  final String separator;
  final String prefix, suffix;
  final Duration duration;

  String get _sign => value < 0 ? '−' : '';

  String get _number {
    final fixed = value.abs().toStringAsFixed(fractionDigits);
    final parts = fixed.split('.');
    var whole = parts[0].padLeft(minDigits, '0');
    if (separator.isNotEmpty) {
      whole = whole.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => separator);
    }
    return '$whole${parts.length > 1 ? '.${parts[1]}' : ''}';
  }

  String get text => '$_sign$prefix$_number$suffix';

  /// Hebrew, Arabic and the other right-to-left blocks.
  static final _rtlScript = RegExp(r'[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFF]');

  @override
  Widget build(BuildContext context) {
    final s = DefaultTextStyle.of(context).style
        .merge(style)
        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final chars = _number.characters.toList();
    final digits = chars.where(_isDigit).join();
    final painter = TextPainter(
      text: TextSpan(text: '0', style: s),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final size = painter.size;
    painter.dispose();
    var seen = 0;
    final cells = <Widget>[];
    for (var i = 0; i < chars.length; i++) {
      final c = chars[i];
      final fromRight = chars.length - 1 - i;
      if (_isDigit(c)) {
        seen++;
        // Everything up to and including this digit: the column's "odometer reading".
        final reading = int.parse(digits.substring(0, seen));
        cells.add(_Digit(key: ValueKey('d$fromRight'), reading: reading, style: s, size: size, duration: duration));
      } else {
        cells.add(Text(c, key: ValueKey('c$fromRight$c'), style: s));
      }
    }
    Widget row(List<Widget> children, [TextDirection? direction]) => Row(
      mainAxisSize: MainAxisSize.min,
      textDirection: direction,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: children,
    );
    // Right-to-left words go either side of the number in reading order.
    // Symbols such as $ and % stay where they are written.
    final rtlAffix = _rtlScript.hasMatch('$prefix$suffix');
    final signed = [
      if (_sign.isNotEmpty) Text(_sign, style: s),
      if (!rtlAffix && prefix.isNotEmpty) Text(prefix, style: s),
      ...cells,
    ];
    return Semantics(
      label: text,
      child: ExcludeSemantics(
        // Long numbers or large text sizes shrink to fit rather than overflow.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: AnimatedSize(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            child: row([
              if (rtlAffix && prefix.isNotEmpty) Text(prefix, style: s),
              row(signed, TextDirection.ltr),
              if (suffix.isNotEmpty) Text(suffix, style: s),
            ], rtlAffix ? TextDirection.rtl : TextDirection.ltr),
          ),
        ),
      ),
    );
  }

  static bool _isDigit(String c) => c.codeUnitAt(0) ^ 0x30 <= 9;
}

class _Digit extends StatefulWidget {
  const _Digit({super.key, required this.reading, required this.style, required this.size, required this.duration});

  final int reading;
  final TextStyle style;
  final Size size;
  final Duration duration;

  @override
  State<_Digit> createState() => _DigitState();
}

class _DigitState extends State<_Digit> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: widget.duration);
  late double _from = widget.reading.toDouble(), _to = widget.reading.toDouble();

  double get _value => _from + (_to - _from) * Curves.easeOutCubic.transform(_c.value);

  @override
  void didUpdateWidget(_Digit oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reading == oldWidget.reading) return;
    final now = _value;
    final target = widget.reading.toDouble();
    // Cap the spin at about one turn so big jumps stay readable.
    _from = (target - now).abs() > 12 ? target - 12 * (target - now).sign : now;
    _to = target;
    isMotionReduced(context) ? _c.value = 1 : _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.size.height;
    return SizedBox(
      width: widget.size.width,
      height: h,
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final v = _value % 10;
            final base = v.floor();
            final f = v - base;
            return Stack(
              children: [
                for (final (k, d) in [(0, base), (1, (base + 1) % 10)])
                  Positioned(
                    left: 0,
                    right: 0,
                    top: (k - f) * h,
                    height: h,
                    child: Opacity(
                      opacity: k == 0 ? 1 - f * .6 : .4 + f * .6,
                      child: Text('$d', style: widget.style, textAlign: TextAlign.center),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A smooth line chart that draws itself in, morphs when [values] change,
/// and shows the value under your finger.
class MotionLineChart extends StatefulWidget {
  const MotionLineChart({super.key, required this.values, this.height = 180, this.color, this.label = _defaultLabel});

  final List<double> values;
  final double height;
  final Color? color;
  final String Function(int index, double value) label;

  static String _defaultLabel(int i, double v) => v.toStringAsFixed(v.abs() >= 100 ? 0 : 1);

  @override
  State<MotionLineChart> createState() => _MotionLineChartState();
}

class _MotionLineChartState extends State<MotionLineChart> with TickerProviderStateMixin {
  late final _draw = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  late final _morph = AnimationController(vsync: this, duration: const Duration(milliseconds: 600), value: 1);
  late List<double> _from = widget.values;
  double? _touchX;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    isMotionReduced(context) ? _draw.value = 1 : _draw.forward();
  }

  @override
  void didUpdateWidget(MotionLineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.values == oldWidget.values) return;
    if (widget.values.length == oldWidget.values.length) {
      _from = _current(oldWidget.values);
      _morph.forward(from: isMotionReduced(context) ? 1 : 0);
    } else {
      _from = widget.values;
      _draw.forward(from: isMotionReduced(context) ? 1 : 0);
    }
  }

  List<double> _current(List<double> target) {
    final t = Curves.easeInOutCubic.transform(_morph.value);
    return [
      for (var i = 0; i < target.length; i++)
        _from.length == target.length ? _from[i] + (target[i] - _from[i]) * t : target[i],
    ];
  }

  @override
  void dispose() {
    _draw.dispose();
    _morph.dispose();
    super.dispose();
  }

  void _touch(double? x) {
    if (x != null && _touchX != null) {
      final n = widget.values.length;
      final w = context.size!.width;
      if ((x / w * (n - 1)).round() != (_touchX! / w * (n - 1)).round()) {
        MotionFeedback.fire(context, MotionMoment.tick);
      }
    }
    setState(() => _touchX = x);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final values = widget.values;
    return Semantics(
      label: values.isEmpty
          ? MotionLabels.of(context).chart
          : MotionLabels.of(context).chartSummary(values.length, widget.label(values.length - 1, values.last)),
      child: GestureDetector(
        onHorizontalDragStart: (d) => _touch(d.localPosition.dx),
        onHorizontalDragUpdate: (d) => _touch(d.localPosition.dx),
        onHorizontalDragEnd: (_) => _touch(null),
        onTapDown: (d) => _touch(d.localPosition.dx),
        onTapUp: (_) => _touch(null),
        child: AnimatedBuilder(
          animation: Listenable.merge([_draw, _morph]),
          builder: (context, _) => CustomPaint(
            size: Size(double.infinity, widget.height),
            painter: _ChartPainter(
              values: _current(values),
              draw: Curves.easeInOutCubic.transform(_draw.value),
              color: widget.color ?? theme.colorScheme.primary,
              grid: theme.colorScheme.outlineVariant.withValues(alpha: .5),
              touchX: _touchX,
              label: widget.label,
              labelStyle: theme.textTheme.labelMedium!.copyWith(
                color: theme.colorScheme.onInverseSurface,
                fontWeight: FontWeight.w700,
              ),
              labelBg: theme.colorScheme.inverseSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.values,
    required this.draw,
    required this.color,
    required this.grid,
    required this.touchX,
    required this.label,
    required this.labelStyle,
    required this.labelBg,
  });

  final List<double> values;
  final double draw;
  final Color color, grid, labelBg;
  final double? touchX;
  final String Function(int, double) label;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    const top = 28.0, bottom = 8.0;
    final lo = values.reduce(math.min), hi = values.reduce(math.max);
    final span = hi - lo == 0 ? 1 : hi - lo;
    Offset at(int i) => Offset(
      i / (values.length - 1) * size.width,
      top + (1 - (values[i] - lo) / span) * (size.height - top - bottom),
    );
    for (var g = 0; g < 3; g++) {
      final y = top + g / 2 * (size.height - top - bottom);
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        Paint()
          ..color = grid
          ..strokeWidth = 1,
      );
    }
    final pts = [for (var i = 0; i < values.length; i++) at(i)];
    final line = Path()..moveTo(pts[0].dx, pts[0].dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = pts[math.max(0, i - 1)], p1 = pts[i], p2 = pts[i + 1], p3 = pts[math.min(pts.length - 1, i + 2)];
      line.cubicTo(
        p1.dx + (p2.dx - p0.dx) / 6,
        p1.dy + (p2.dy - p0.dy) / 6,
        p2.dx - (p3.dx - p1.dx) / 6,
        p2.dy - (p3.dy - p1.dy) / 6,
        p2.dx,
        p2.dy,
      );
    }
    final PathMetric metric = line.computeMetrics().first;
    final len = metric.length * draw;
    final drawn = metric.extractPath(0, len);
    final tip = metric.getTangentForOffset(len)?.position ?? pts.last;

    final area = Path.from(drawn)
      ..lineTo(tip.dx, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: .28), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      drawn,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    if (touchX == null && draw > 0) {
      canvas.drawCircle(tip, 9, Paint()..color = color.withValues(alpha: .2));
      canvas.drawCircle(tip, 5, Paint()..color = color);
    }
    if (touchX case final x?) {
      final i = (x / size.width * (values.length - 1)).round().clamp(0, values.length - 1);
      final p = pts[i];
      canvas.drawLine(
        Offset(p.dx, top - 6),
        Offset(p.dx, size.height),
        Paint()
          ..color = grid
          ..strokeWidth = 1.5,
      );
      canvas.drawCircle(p, 7, Paint()..color = Colors.white);
      canvas.drawCircle(p, 5, Paint()..color = color);
      final tp = TextPainter(
        text: TextSpan(text: label(i, values[i]), style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      final box = Rect.fromCenter(center: Offset(p.dx, 12), width: tp.width + 16, height: tp.height + 8);
      final shifted = box.shift(Offset(-math.min(0, box.left) - math.max(0, box.right - size.width), 0));
      canvas.drawRRect(RRect.fromRectAndRadius(shifted, const Radius.circular(8)), Paint()..color = labelBg);
      tp.paint(canvas, shifted.topLeft + const Offset(8, 4));
      tp.dispose();
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) => true;
}

/// Star rating. Stars fill one after another with a pop; tap or drag across.
class MotionRating extends StatelessWidget {
  const MotionRating({super.key, required this.value, required this.onChanged, this.count = 5, this.size = 36});

  final int value;
  final ValueChanged<int>? onChanged;
  final int count;
  final double size;

  void _set(BuildContext context, double x) {
    // Right to left, the first star is at the right edge.
    final dx = Directionality.of(context) == TextDirection.rtl ? context.size!.width - x : x;
    final v = ((dx / size).floor() + 1).clamp(1, count);
    if (v != value) {
      MotionFeedback.fire(context, MotionMoment.tick);
      onChanged?.call(v);
    }
  }

  @override
  Widget build(BuildContext context) {
    final change = onChanged;
    return Semantics(
      slider: true,
      label: MotionLabels.of(context).rating,
      value: MotionLabels.of(context).ratingValue(value, count),
      increasedValue: MotionLabels.of(context).ratingValue(math.min(count, value + 1), count),
      decreasedValue: MotionLabels.of(context).ratingValue(math.max(0, value - 1), count),
      onIncrease: change == null || value >= count ? null : () => change(value + 1),
      onDecrease: change == null || value <= 0 ? null : () => change(value - 1),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: change == null ? null : (d) => _set(context, d.localPosition.dx),
        onHorizontalDragUpdate: change == null ? null : (d) => _set(context, d.localPosition.dx),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [for (var i = 0; i < count; i++) _Star(filled: i < value, index: i, value: value, size: size)],
        ),
      ),
    );
  }
}

class _Star extends StatefulWidget {
  const _Star({required this.filled, required this.index, required this.value, required this.size});

  final bool filled;
  final int index, value;
  final double size;

  @override
  State<_Star> createState() => _StarState();
}

class _StarState extends State<_Star> {
  final _controller = MotionController();
  Timer? _timer;

  @override
  void didUpdateWidget(_Star oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.filled == oldWidget.filled) return;
    // Cascade outward from the old value.
    final step = widget.filled ? widget.index - oldWidget.value : oldWidget.value - 1 - widget.index;
    _timer?.cancel();
    final instant = isMotionReduced(context);
    _timer = Timer(Duration(milliseconds: instant ? 0 : 55 * math.max(0, step)), () {
      if (mounted) _controller.play(widget.filled ? 'rate' : 'unrate', instant: instant);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: widget.size,
    height: widget.size,
    child: OverflowBox(
      maxWidth: widget.size * 48 / 31,
      maxHeight: widget.size * 48 / 31,
      child: MotionLottie(
        MotionAsset.star,
        controller: _controller,
        size: widget.size * 48 / 31,
        initialMarker: widget.filled ? 'rate' : 'unrate',
        initialAtEnd: true,
      ),
    ),
  );
}

/// Numbered steps joined by a line that fills as you advance; finished
/// steps pop a check.
class MotionStepper extends StatelessWidget {
  const MotionStepper({super.key, required this.steps, required this.current});

  final List<String> steps;

  /// Index of the active step; `steps.length` means all done.
  final int current;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    Widget half(bool filled, bool visible) => Expanded(
      child: visible
          ? Container(
              height: 3,
              color: scheme.outlineVariant,
              alignment: AlignmentDirectional.centerStart,
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: filled ? 1 : 0),
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeInOutCubic,
                builder: (context, f, _) => FractionallySizedBox(
                  widthFactor: f,
                  child: Container(color: scheme.primary),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < steps.length; i++)
          Expanded(
            child: Semantics(
              label: MotionLabels.of(context).stepperStep(
                steps[i],
                i + 1,
                steps.length,
                i < current
                    ? MotionStepState.done
                    : i == current
                    ? MotionStepState.current
                    : MotionStepState.upcoming,
              ),
              child: ExcludeSemantics(
                child: Column(
                  children: [
                    SizedBox(
                      height: 36,
                      child: Row(
                        children: [
                          half(i <= current, i > 0),
                          _StepDot(number: i + 1, done: i < current, active: i == current),
                          half(i < current, i < steps.length - 1),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 250),
                      style: text.labelMedium!.copyWith(
                        color: i <= current ? scheme.onSurface : scheme.onSurfaceVariant,
                        fontWeight: i == current ? FontWeight.w700 : FontWeight.w500,
                      ),
                      child: Text(steps[i], textAlign: TextAlign.center, maxLines: 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({required this.number, required this.done, required this.active});

  final int number;
  final bool done, active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done
            ? scheme.primary
            : active
            ? scheme.primaryContainer
            : scheme.surfaceContainerHigh,
        border: Border.all(color: done || active ? scheme.primary : scheme.outlineVariant, width: 2),
        boxShadow: [
          if (active) BoxShadow(color: scheme.primary.withValues(alpha: .25), blurRadius: 0, spreadRadius: 5),
        ],
      ),
      alignment: Alignment.center,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 460),
        switchInCurve: MotionSpringCurve.bouncy,
        transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
        child: done
            ? Icon(Icons.check_rounded, key: const ValueKey('done'), size: 18, color: scheme.onPrimary)
            : Text(
                '$number',
                key: ValueKey('n$number'),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: active ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
                ),
              ),
      ),
    );
  }
}

/// A ring that empties over [duration] around a rolling mm:ss counter.
/// The last seconds pulse red with a tick you can feel.
class MotionCountdown extends StatefulWidget {
  const MotionCountdown({super.key, required this.duration, this.onDone, this.size = 140, this.warnAt = 5});

  final Duration duration;
  final VoidCallback? onDone;
  final double size;
  final int warnAt;

  @override
  State<MotionCountdown> createState() => _MotionCountdownState();
}

class _MotionCountdownState extends State<MotionCountdown> with TickerProviderStateMixin {
  late final _c =
      AnimationController(vsync: this, duration: widget.duration, animationBehavior: AnimationBehavior.preserve)
        ..addListener(_tick)
        ..addStatusListener(_status);
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));
  late int _left = _seconds;

  int get _seconds => (widget.duration.inMilliseconds / 1000).ceil();

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void didUpdateWidget(MotionCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration == oldWidget.duration) return;
    _left = _seconds;
    _c
      ..duration = widget.duration
      ..forward(from: 0);
  }

  void _tick() {
    final left = ((1 - _c.value) * widget.duration.inMilliseconds / 1000).ceil();
    if (left == _left) return;
    setState(() => _left = left);
    if (left <= widget.warnAt && left > 0) {
      MotionFeedback.fire(context, MotionMoment.tick);
      if (!isMotionReduced(context)) _pulse.forward(from: 0);
    }
  }

  void _status(AnimationStatus s) {
    if (s.isCompleted) {
      MotionFeedback.fire(context, MotionMoment.warning);
      widget.onDone?.call();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final warn = _left <= widget.warnAt;
    final color = warn ? scheme.error : scheme.primary;
    final style = Theme.of(context).textTheme.headlineMedium!.copyWith(fontWeight: FontWeight.w800, color: color);
    return Semantics(
      label: MotionLabels.of(context).timeLeft,
      value: MotionLabels.of(context).secondsLeft(_left),
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: Listenable.merge([_c, _pulse]),
          builder: (context, child) => CustomPaint(
            painter: _RingPainter(1 - _c.value, color, scheme.surfaceContainerHigh),
            child: Transform.scale(scale: 1 + .12 * math.sin(_pulse.value * math.pi), child: child),
          ),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              textDirection: TextDirection.ltr,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                MotionCounter(value: _left ~/ 60, style: style, duration: const Duration(milliseconds: 420)),
                Text(':', style: style),
                MotionCounter(
                  value: _left % 60,
                  minDigits: 2,
                  style: style,
                  duration: const Duration(milliseconds: 420),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.left, this.color, this.track);

  final double left;
  final Color color, track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final ring = rect.deflate(8);
    canvas.drawArc(
      ring,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10,
    );
    canvas.drawArc(
      ring,
      -math.pi / 2,
      math.pi * 2 * left,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.left != left || old.color != color;
}
