import 'package:material_ui/material_ui.dart';

import 'effects.dart';
import 'navigation.dart' show motionEmphasized;
import 'palette.dart';
import 'labels.dart';

/// Paints a moving sheen across every [SkeletonBox] below it.
class MotionSkeleton extends StatefulWidget {
  const MotionSkeleton({super.key, required this.child});

  final Widget child;

  @override
  State<MotionSkeleton> createState() => _MotionSkeletonState();
}

class _MotionSkeletonState extends State<MotionSkeleton> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = isMotionReduced(context);
    if (reduce) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = MotionPalette.of(context).muted;
    final light = base.computeLuminance() > .35;
    final sheen = Color.lerp(base, Colors.white, light ? .7 : .14)!;
    return Semantics(
      label: MotionLabels.of(context).loading,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _c,
          child: widget.child,
          builder: (context, child) => ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) => LinearGradient(
              colors: [base, sheen, base],
              stops: const [.35, .5, .65],
              begin: const Alignment(-1, -.3),
              end: const Alignment(1, .3),
              transform: _Slide(_c.value),
            ).createShader(bounds),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _Slide extends GradientTransform {
  const _Slide(this.t);

  final double t;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * (t * 2.6 - 1.3), 0, 0);
}

/// A placeholder block. Wrap a layout of these in [MotionSkeleton].
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, this.height = 14, this.radius = 7});

  const SkeletonBox.circle({super.key, double size = 44}) : width = size, height = size, radius = size / 2;

  final double? width;
  final double height, radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(color: MotionPalette.of(context).muted, borderRadius: BorderRadius.circular(radius)),
  );
}

/// A ready-made placeholder row: avatar plus two lines.
class SkeletonListTile extends StatelessWidget {
  const SkeletonListTile({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 10),
    child: Row(
      children: [
        SkeletonBox.circle(),
        SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FractionallySizedBox(widthFactor: .55, child: SkeletonBox(height: 13)),
              SizedBox(height: 8),
              SkeletonBox(height: 11),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Cross-fades from [skeleton] to [child] when [loading] turns false, with
/// the content settling up a few pixels.
class MotionReveal extends StatelessWidget {
  const MotionReveal({super.key, required this.loading, required this.skeleton, required this.child});

  final bool loading;
  final Widget skeleton, child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 420),
    switchInCurve: motionEmphasized,
    switchOutCurve: Curves.easeIn,
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, .03), end: Offset.zero).animate(animation),
        child: child,
      ),
    ),
    child: loading
        ? KeyedSubtree(
            key: const ValueKey('skeleton'),
            child: MotionSkeleton(child: skeleton),
          )
        : KeyedSubtree(key: const ValueKey('content'), child: child),
  );
}
