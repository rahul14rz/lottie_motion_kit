import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import 'effects.dart';
import 'haptics.dart';

/// A modal bottom sheet that rises on a spring and follows your finger
/// when dragged down.
Future<T?> showMotionSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
}) {
  MotionFeedback.fire(context, MotionMoment.tap);
  final reduce = isMotionReduced(context);
  return showModalBottomSheet<T>(
    context: context,
    builder: builder,
    isScrollControlled: isScrollControlled,
    showDragHandle: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    sheetAnimationStyle: reduce
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: Duration(milliseconds: 560),
            curve: MotionSpringCurve(stiffness: 300, damping: 25, seconds: .56),
            reverseDuration: Duration(milliseconds: 220),
            reverseCurve: Curves.easeInCubic,
          ),
  );
}

/// A dialog that pops in on a spring over a blurred backdrop.
Future<T?> showMotionDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  final reduce = isMotionReduced(context);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: .32),
    transitionDuration: reduce ? Duration.zero : const Duration(milliseconds: 520),
    pageBuilder: (context, animation, secondaryAnimation) => SafeArea(child: Builder(builder: builder)),
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final spring = CurvedAnimation(
        parent: animation,
        curve: const MotionSpringCurve(stiffness: 340, damping: 20, seconds: .52),
        reverseCurve: Curves.easeInCubic,
      );
      final fade = CurvedAnimation(parent: animation, curve: const Interval(0, .4), reverseCurve: Curves.easeIn);
      return Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: fade,
                builder: (context, _) => BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8 * fade.value, sigmaY: 8 * fade.value),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
          FadeTransition(
            opacity: fade,
            child: ScaleTransition(scale: Tween(begin: .88, end: 1.0).animate(spring), child: child),
          ),
        ],
      );
    },
  );
}
