import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'effects.dart';
import 'geometry.dart';
import 'navigation.dart' show motionEmphasized;

const _exit = Cubic(.3, 0, .8, .15);

/// Shared-axis page transition: the new page slides in a short way and fades
/// up while the old one drifts back and fades out.
///
/// ```dart
/// pageTransitionsTheme: const PageTransitionsTheme(builders: {
///   TargetPlatform.android: MotionPageTransitionsBuilder(),
///   TargetPlatform.iOS: CupertinoPageTransitionsBuilder(), // package:cupertino_ui; keeps swipe-back
/// }),
/// ```
class MotionPageTransitionsBuilder extends PageTransitionsBuilder {
  const MotionPageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 420);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => MotionSharedAxis(animation: animation, secondaryAnimation: secondaryAnimation, child: child);
}

/// A route using the shared-axis transition.
class MotionPageRoute<T> extends PageRouteBuilder<T> {
  MotionPageRoute({required WidgetBuilder builder, super.settings})
    : super(
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 340),
        pageBuilder: (context, _, _) => builder(context),
        transitionsBuilder: (context, animation, secondary, child) =>
            MotionSharedAxis(animation: animation, secondaryAnimation: secondary, child: child),
      );
}

class MotionSharedAxis extends StatelessWidget {
  const MotionSharedAxis({super.key, required this.animation, required this.secondaryAnimation, required this.child});

  final Animation<double> animation, secondaryAnimation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    return AnimatedBuilder(
      animation: Listenable.merge([animation, secondaryAnimation]),
      child: child,
      builder: (context, child) {
        final inCurve = animation.status == AnimationStatus.reverse ? _exit.flipped : motionEmphasized;
        final a = inCurve.transform(animation.value);
        final s = motionEmphasized.transform(secondaryAnimation.value);
        final fadeIn = const Interval(.25, 1).transform(animation.value);
        final fadeOut = 1 - const Interval(0, .35).transform(secondaryAnimation.value);
        return Opacity(
          opacity: (fadeIn * fadeOut).clamp(0.0, 1.0),
          child: Transform.translate(offset: Offset(rtl * ((1 - a) * 36 - s * 36), 0), child: child),
        );
      },
    );
  }
}

/// A card that expands into a full page (container transform) and shrinks
/// back into place when the page pops.
class MotionContainer extends StatefulWidget {
  const MotionContainer({
    super.key,
    required this.closedBuilder,
    required this.openBuilder,
    this.closedRadius = 20,
    this.closedColor,
    this.openColor,
  });

  final Widget Function(BuildContext context, VoidCallback open) closedBuilder;
  final Widget Function(BuildContext context, VoidCallback close) openBuilder;
  final double closedRadius;
  final Color? closedColor, openColor;

  @override
  State<MotionContainer> createState() => _MotionContainerState();
}

class _MotionContainerState extends State<MotionContainer> {
  final _key = GlobalKey();
  bool _hidden = false;

  void _open() {
    final navigator = Navigator.of(context);
    final rect = rectInNavigator(_key.currentContext!, navigator);
    final scheme = Theme.of(context).colorScheme;
    setState(() => _hidden = true);
    navigator.push(
      _ContainerRoute(
        source: rect,
        radius: widget.closedRadius,
        closedColor: widget.closedColor ?? scheme.surfaceContainerLow,
        openColor: widget.openColor ?? scheme.surface,
        scrim: scheme.scrim,
        closed: widget.closedBuilder(context, () {}),
        openBuilder: widget.openBuilder,
        onDismissed: () {
          if (mounted) setState(() => _hidden = false);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Visibility.maintain(
    visible: !_hidden,
    child: Material(
      key: _key,
      color: widget.closedColor ?? Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(widget.closedRadius),
      clipBehavior: Clip.antiAlias,
      child: widget.closedBuilder(context, _open),
    ),
  );
}

class _ContainerRoute<T> extends PageRoute<T> {
  _ContainerRoute({
    required this.source,
    required this.radius,
    required this.closedColor,
    required this.openColor,
    required this.scrim,
    required this.closed,
    required this.openBuilder,
    required this.onDismissed,
  });

  final Rect source;
  final double radius;
  final Color closedColor, openColor, scrim;
  final Widget closed;
  final Widget Function(BuildContext, VoidCallback) openBuilder;
  final VoidCallback onDismissed;

  @override
  bool get opaque => false;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 480);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 380);

  @override
  void dispose() {
    onDismissed();
    super.dispose();
  }

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) =>
      openBuilder(context, () => Navigator.of(context).maybePop());

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (isMotionReduced(context)) {
      return FadeTransition(opacity: animation, child: child);
    }
    final screen = MediaQuery.sizeOf(context);
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, page) {
        final curve = animation.status == AnimationStatus.reverse
            ? const Cubic(.3, 0, .2, 1)
            : const Cubic(.2, 0, 0, 1);
        final v = curve.transform(animation.value);
        if (animation.isCompleted) return page!;
        final rect = Rect.lerp(source, Offset.zero & screen, v)!;
        final closedOpacity = 1 - const Interval(0, .3).transform(v);
        final openOpacity = const Interval(.2, .6).transform(v);
        return Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: ColoredBox(color: scrim.withValues(alpha: .3 * v)),
              ),
            ),
            Positioned.fromRect(
              rect: rect,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(lerpDouble(radius, 0, v)!),
                child: ColoredBox(
                  color: Color.lerp(closedColor, openColor, openOpacity)!,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Opacity(
                        opacity: openOpacity,
                        child: FittedBox(
                          fit: BoxFit.fitWidth,
                          alignment: Alignment.topCenter,
                          child: SizedBox.fromSize(size: screen, child: page),
                        ),
                      ),
                      if (closedOpacity > 0)
                        Opacity(
                          opacity: closedOpacity,
                          child: FittedBox(
                            fit: BoxFit.fitWidth,
                            alignment: Alignment.topCenter,
                            child: SizedBox.fromSize(
                              size: source.size,
                              child: Material(color: closedColor, child: closed),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
