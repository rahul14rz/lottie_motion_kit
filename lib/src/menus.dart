import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import 'effects.dart';
import 'geometry.dart';
import 'haptics.dart';
import 'labels.dart';

/// One row in a [MotionContextMenu] or [MotionMenuButton].
@immutable
class MotionMenuAction {
  const MotionMenuAction({required this.label, required this.onSelected, this.icon, this.destructive = false});

  final String label;
  final IconData? icon;
  final VoidCallback onSelected;
  final bool destructive;
}

/// Long-press to lift the child over a blurred backdrop with a menu of
/// [actions], like iOS context menus.
class MotionContextMenu extends StatelessWidget {
  const MotionContextMenu({super.key, required this.child, required this.actions});

  final Widget child;
  final List<MotionMenuAction> actions;

  @override
  Widget build(BuildContext context) => Semantics(
    onLongPressHint: MotionLabels.of(context).showActions,
    child: MotionPressable(
      scale: .97,
      moment: null,
      onLongPress: () {
        MotionFeedback.fire(context, MotionMoment.pop);
        showMotionMenu(context, anchor: _rectOf(context), actions: actions, preview: child);
      },
      child: child,
    ),
  );
}

/// A button that opens a menu of [actions] growing out of it.
class MotionMenuButton extends StatelessWidget {
  const MotionMenuButton({super.key, required this.child, required this.actions, this.tooltip});

  final Widget child;
  final List<MotionMenuAction> actions;
  final String? tooltip;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: tooltip,
    child: MotionPressable(
      onTap: () => showMotionMenu(context, anchor: _rectOf(context), actions: actions),
      child: child,
    ),
  );
}

Rect _rectOf(BuildContext context) => rectInNavigator(context, Navigator.of(context, rootNavigator: true));

/// Shows a menu next to [anchor], in the root navigator's coordinates (see
/// [rectInNavigator]; in a full-screen app these are global coordinates).
/// With [preview], the screen blurs and the preview is lifted in place above it.
Future<void> showMotionMenu(
  BuildContext context, {
  required Rect anchor,
  required List<MotionMenuAction> actions,
  Widget? preview,
}) => Navigator.of(context, rootNavigator: true).push(
  _MenuRoute(barrierLabel: MotionLabels.of(context).dismissMenu, anchor: anchor, actions: actions, preview: preview),
);

class _MenuRoute extends PopupRoute<void> {
  _MenuRoute({required this.barrierLabel, required this.anchor, required this.actions, this.preview});

  final Rect anchor;
  final List<MotionMenuAction> actions;
  final Widget? preview;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  final String barrierLabel;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 460);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 180);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) =>
      _MenuOverlay(route: this, animation: animation);
}

class _MenuOverlay extends StatelessWidget {
  const _MenuOverlay({required this.route, required this.animation});

  final _MenuRoute route;
  final Animation<double> animation;

  static const _itemHeight = 48.0, _width = 232.0, _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final anchor = route.anchor;
    final height = route.actions.length * _itemHeight + 12;
    final below = anchor.bottom + _gap + height < size.height - pad.bottom - 16;
    final top = below ? anchor.bottom + _gap : math.max(pad.top + 8, anchor.top - _gap - height);
    final left = (anchor.center.dx < size.width / 2 ? anchor.left : anchor.right - _width)
        .clamp(16.0, math.max(16.0, size.width - 16 - _width))
        .toDouble();
    final originX = ((anchor.center.dx - left) / _width * 2 - 1).clamp(-1.0, 1.0);
    final spring = CurvedAnimation(
      parent: animation,
      curve: MotionSpringCurve.snappy,
      reverseCurve: Curves.easeInCubic,
    );
    final fade = CurvedAnimation(parent: animation, curve: const Interval(0, .35), reverseCurve: Curves.easeIn);
    final scheme = Theme.of(context).colorScheme;
    final dim = route.preview != null;

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).pop(),
            child: dim
                ? AnimatedBuilder(
                    animation: fade,
                    builder: (context, _) => BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 12 * fade.value, sigmaY: 12 * fade.value),
                      child: ColoredBox(color: Colors.black.withValues(alpha: .22 * fade.value)),
                    ),
                  )
                : const SizedBox.expand(),
          ),
        ),
        if (route.preview case final preview?)
          Positioned.fromRect(
            rect: anchor,
            child: IgnorePointer(
              child: ScaleTransition(scale: Tween(begin: .97, end: 1.03).animate(spring), child: preview),
            ),
          ),
        Positioned(
          left: left,
          top: top,
          width: _width,
          child: FadeTransition(
            opacity: fade,
            child: ScaleTransition(
              alignment: Alignment(originX, below ? -1 : 1),
              scale: Tween(begin: .6, end: 1.0).animate(spring),
              child: Material(
                color: scheme.surfaceContainerHigh,
                elevation: 12,
                shadowColor: Colors.black45,
                borderRadius: BorderRadius.circular(18),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [for (final (i, action) in route.actions.indexed) _item(context, i, action)],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _item(BuildContext context, int i, MotionMenuAction action) {
    final n = route.actions.length;
    final start = (.08 + i * .3 / n).clamp(0.0, .6);
    final t = CurvedAnimation(
      parent: animation,
      curve: Interval(start, math.min(1, start + .45), curve: Curves.easeOutCubic),
    );
    final color = action.destructive ? Theme.of(context).colorScheme.error : null;
    return AnimatedBuilder(
      animation: t,
      builder: (context, child) => Opacity(
        opacity: t.value,
        child: Transform.translate(offset: Offset(0, (1 - t.value) * 10), child: child),
      ),
      child: InkWell(
        onTap: () {
          MotionFeedback.fire(context, MotionMoment.tap);
          Navigator.of(context).pop();
          action.onSelected();
        },
        child: SizedBox(
          height: _itemHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    action.label,
                    style: TextStyle(color: color, fontWeight: FontWeight.w500),
                  ),
                ),
                if (action.icon case final icon?) Icon(icon, size: 20, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
