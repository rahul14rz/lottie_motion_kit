import 'package:material_ui/material_ui.dart';

import 'assets.dart';
import 'controller.dart';
import 'haptics.dart';
import 'motion_lottie.dart';

/// Full-screen confetti over everything, for milestones. Touches pass
/// through. Skipped (haptic only) when reduced motion is on.
abstract final class MotionCelebration {
  static Future<void> show(BuildContext context) async {
    MotionFeedback.fire(context, MotionMoment.reward);
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    final controller = MotionController();
    final entry = OverlayEntry(
      builder: (_) => IgnorePointer(
        child: SizedBox.expand(
          child: MotionLottie(MotionAsset.confetti, controller: controller, fit: BoxFit.cover),
        ),
      ),
    );
    final overlay = Navigator.maybeOf(context, rootNavigator: true)?.overlay ??
        Overlay.of(context, rootOverlay: true);
    overlay.insert(entry);
    try {
      await controller.play('burst');
    } finally {
      entry.remove();
    }
  }
}
