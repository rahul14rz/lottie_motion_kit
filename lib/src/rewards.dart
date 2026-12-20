import 'package:material_ui/material_ui.dart';

import 'assets.dart';
import 'celebration.dart';
import 'controller.dart';
import 'effects.dart';
import 'haptics.dart';
import 'motion_lottie.dart';
import 'numbers.dart';
import 'sheets.dart';

/// A streak flame with a rolling day count. When [count] goes up the flame
/// re-ignites.
class MotionStreak extends StatefulWidget {
  const MotionStreak({super.key, required this.count, this.label = 'day streak', this.size = 64});

  final int count;
  final String label;
  final double size;

  @override
  State<MotionStreak> createState() => _MotionStreakState();
}

class _MotionStreakState extends State<MotionStreak> {
  final _controller = MotionController();
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _ignite();
  }

  @override
  void didUpdateWidget(MotionStreak oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.count > oldWidget.count) {
      MotionFeedback.fire(context, MotionMoment.pop);
      _ignite();
    }
  }

  Future<void> _ignite() async {
    final instant = isMotionReduced(context);
    await _controller.play('ignite', instant: instant);
    if (mounted && !instant) _controller.loop('loop');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      label: '${widget.count} ${widget.label}',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            MotionLottie(MotionAsset.streak, controller: _controller, size: widget.size),
            const SizedBox(width: 4),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MotionCounter(
                  value: widget.count,
                  style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800, height: 1.05),
                ),
                Text(
                  widget.label,
                  style: text.labelMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// What a [MotionReward] celebrates.
enum MotionRewardKind {
  badge(MotionAsset.badge, 'unlock'),
  levelUp(MotionAsset.levelUp, 'play');

  const MotionRewardKind(this.asset, this.marker);
  final MotionAsset asset;
  final String marker;
}

/// A reward moment: confetti over a card where the badge drops in, or the
/// level-up chevrons stack.
abstract final class MotionReward {
  static Future<void> show(
    BuildContext context, {
    required MotionRewardKind kind,
    required String title,
    String? message,
    String buttonLabel = 'Nice!',
  }) {
    MotionFeedback.fire(context, MotionMoment.reward);
    final dialog = showMotionDialog<void>(
      context: context,
      builder: (context) {
        final text = Theme.of(context).textTheme;
        final scheme = Theme.of(context).colorScheme;
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Material(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(32),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(child: MotionLottie(kind.asset, autoplay: kind.marker, size: 200)),
                    MotionEntrance(
                      delay: const Duration(milliseconds: 380),
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    if (message case final message?)
                      MotionEntrance(
                        delay: const Duration(milliseconds: 440),
                        child: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            message,
                            textAlign: TextAlign.center,
                            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ),
                      ),
                    const SizedBox(height: 20),
                    MotionEntrance(
                      delay: const Duration(milliseconds: 500),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton(onPressed: () => Navigator.of(context).pop(), child: Text(buttonLabel)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    MotionCelebration.show(context);
    return dialog;
  }
}
