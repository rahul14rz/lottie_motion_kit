import 'package:material_ui/material_ui.dart';

import 'effects.dart';
import 'feedback.dart';
import 'haptics.dart';

/// Swipe left to delete. The bin grows as you drag and pops when releasing
/// would delete. With [onUndo], a toast offers to bring the item back.
class MotionSwipeToDelete extends StatefulWidget {
  const MotionSwipeToDelete({
    required Key super.key,
    required this.child,
    required this.onDelete,
    this.onUndo,
    this.deletedLabel = 'Deleted',
    this.undoLabel = 'Undo',
    this.borderRadius = BorderRadius.zero,
  });

  final Widget child;
  final VoidCallback onDelete;
  final VoidCallback? onUndo;
  final String deletedLabel, undoLabel;
  final BorderRadius borderRadius;

  @override
  State<MotionSwipeToDelete> createState() => _MotionSwipeToDeleteState();
}

class _MotionSwipeToDeleteState extends State<MotionSwipeToDelete> {
  static const _threshold = .4;
  double _progress = 0;
  bool _armed = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final grow = (_progress / _threshold).clamp(0.0, 1.0);
    return Dismissible(
      key: widget.key!,
      direction: DismissDirection.endToStart,
      dismissThresholds: const {DismissDirection.endToStart: _threshold},
      onUpdate: (d) {
        if (d.reached != _armed) MotionFeedback.fire(context, MotionMoment.tick);
        setState(() {
          _armed = d.reached;
          _progress = d.progress;
        });
      },
      onDismissed: (_) {
        MotionFeedback.fire(context, MotionMoment.delete);
        if (widget.onUndo case final undo?) {
          MotionToast.show(
            context,
            widget.deletedLabel,
            kind: MotionToastKind.plain,
            actionLabel: widget.undoLabel,
            onAction: undo,
          );
        }
        widget.onDelete();
      },
      background: ClipRRect(
        borderRadius: widget.borderRadius,
        child: ColoredBox(
          color: Color.lerp(scheme.errorContainer, scheme.error, grow)!,
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 28),
              child: AnimatedScale(
                scale: _armed ? 1.25 : .6 + .4 * grow,
                duration: const Duration(milliseconds: 420),
                curve: MotionSpringCurve.bouncy,
                child: AnimatedRotation(
                  turns: _armed ? -.04 : 0,
                  duration: const Duration(milliseconds: 300),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    color: grow > .5 ? scheme.onError : scheme.onErrorContainer,
                    size: 26,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      child: widget.child,
    );
  }
}

/// A reorderable list whose dragged item lifts with a shadow and a slight
/// scale, with a haptic on pick-up and drop.
class MotionReorderableList extends StatelessWidget {
  const MotionReorderableList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    required this.onReorder,
    this.padding,
    this.radius = 16,
  });

  final int itemCount;

  /// Every item needs a unique key.
  final IndexedWidgetBuilder itemBuilder;

  /// Called with the old and new index (already adjusted for the removal).
  final void Function(int from, int to) onReorder;
  final EdgeInsets? padding;
  final double radius;

  @override
  Widget build(BuildContext context) => ReorderableListView.builder(
    padding: padding,
    itemCount: itemCount,
    itemBuilder: itemBuilder,
    onReorderStart: (_) => MotionFeedback.fire(context, MotionMoment.select),
    onReorderEnd: (_) => MotionFeedback.fire(context, MotionMoment.tick),
    onReorderItem: onReorder,
    proxyDecorator: (child, index, animation) => AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(animation.value);
        return Transform.scale(
          scale: 1 + .035 * t,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .18 * t),
                  blurRadius: 24 * t,
                  offset: Offset(0, 10 * t),
                ),
              ],
            ),
            child: Material(type: MaterialType.transparency, child: child),
          ),
        );
      },
      child: child,
    ),
  );
}
