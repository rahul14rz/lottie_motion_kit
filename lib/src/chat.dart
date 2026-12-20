import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import 'assets.dart';
import 'controller.dart';
import 'effects.dart';
import 'geometry.dart';
import 'haptics.dart';
import 'labels.dart';
import 'motion_lottie.dart';
import 'palette.dart';

/// Delivery state of a sent message.
enum MotionReceipt {
  sending(null),
  sent('sent'),
  delivered('delivered'),
  read('read');

  const MotionReceipt(this.marker);
  final String? marker;
}

/// A chat bubble that springs out of its tail corner. Long-press to react
/// when [onReact] is set; the chosen reaction pops onto the bubble.
class MotionMessageBubble extends StatefulWidget {
  const MotionMessageBubble({
    super.key,
    required this.child,
    required this.isMe,
    this.time,
    this.receipt,
    this.reaction,
    this.onReact,
    this.reactions = const ['❤️', '😂', '😮', '😢', '🙏', '👍'],
    this.animate = true,
  });

  final Widget child;
  final bool isMe;
  final String? time;

  /// Ticks for your own messages.
  final MotionReceipt? receipt;
  final String? reaction;

  /// Called with the picked reaction, or null when the current one is removed.
  final ValueChanged<String?>? onReact;
  final List<String> reactions;

  /// Spring in when first built. Turn off for history loaded at once.
  final bool animate;

  @override
  State<MotionMessageBubble> createState() => _MotionMessageBubbleState();
}

class _MotionMessageBubbleState extends State<MotionMessageBubble> with SingleTickerProviderStateMixin {
  late final _c = AnimationController.unbounded(vsync: this, value: 1);
  final _bubbleKey = GlobalKey();

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.animate && !isMotionReduced(context)) {
      _c.value = 0;
      _c.animateWith(SpringSimulation(const SpringDescription(mass: 1, stiffness: 420, damping: 24), 0, 1, 0));
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _pickReaction() async {
    final navigator = Navigator.of(context, rootNavigator: true);
    final rect = rectInNavigator(_bubbleKey.currentContext!, navigator);
    MotionFeedback.fire(context, MotionMoment.pop);
    final picked = await navigator.push(
      _ReactionRoute(
        barrierLabel: MotionLabels.of(context).dismissReactions,
        anchor: rect,
        isMe: widget.isMe,
        reactions: widget.reactions,
        current: widget.reaction,
      ),
    );
    if (picked == null || !mounted) return;
    MotionFeedback.fire(context, MotionMoment.select);
    widget.onReact?.call(picked == widget.reaction ? null : picked);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final me = widget.isMe;
    final fg = me ? scheme.onPrimary : scheme.onSurface;
    const r = Radius.circular(20), tail = Radius.circular(6);
    final bubble = Container(
      key: _bubbleKey,
      padding: const EdgeInsets.fromLTRB(14, 10, 12, 8),
      decoration: BoxDecoration(
        color: me ? scheme.primary : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.only(topLeft: r, topRight: r, bottomLeft: me ? r : tail, bottomRight: me ? tail : r),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: fg, fontSize: 15.5, height: 1.3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(alignment: AlignmentDirectional.centerStart, widthFactor: 1, child: widget.child),
            if (widget.time != null || widget.receipt != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.time case final time?)
                      Text(time, style: TextStyle(fontSize: 11.5, color: fg.withValues(alpha: .7))),
                    if (widget.receipt case final receipt?) ...[
                      const SizedBox(width: 4),
                      _Receipt(receipt: receipt, color: fg),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
    final reaction = AnimatedSwitcher(
      duration: const Duration(milliseconds: 480),
      switchInCurve: MotionSpringCurve.bouncy,
      transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
      child: widget.reaction == null
          ? const SizedBox.shrink()
          : Container(
              key: ValueKey(widget.reaction),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: scheme.surface, width: 2),
              ),
              child: Text(widget.reaction!, style: const TextStyle(fontSize: 14)),
            ),
    );
    return Align(
      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: .8,
        alignment: me ? Alignment.centerRight : Alignment.centerLeft,
        child: Align(
          alignment: me ? Alignment.centerRight : Alignment.centerLeft,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, child) => Opacity(
              opacity: _c.value.clamp(0.0, 1.0),
              alwaysIncludeSemantics: true, // announce the message without waiting for the entrance
              child: Transform.translate(
                offset: Offset((1 - _c.value) * (me ? 28 : -28), 0),
                child: Transform.scale(
                  scale: .55 + .45 * _c.value,
                  alignment: me ? Alignment.bottomRight : Alignment.bottomLeft,
                  child: child,
                ),
              ),
            ),
            child: Padding(
              padding: EdgeInsets.only(bottom: widget.reaction == null ? 0 : 14),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  GestureDetector(onLongPress: widget.onReact == null ? null : _pickReaction, child: bubble),
                  Positioned(bottom: -16, left: me ? 8 : null, right: me ? null : 8, child: reaction),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Receipt extends StatefulWidget {
  const _Receipt({required this.receipt, required this.color});

  final MotionReceipt receipt;
  final Color color;

  @override
  State<_Receipt> createState() => _ReceiptState();
}

class _ReceiptState extends State<_Receipt> {
  final _controller = MotionController();

  @override
  void didUpdateWidget(_Receipt oldWidget) {
    super.didUpdateWidget(oldWidget);
    final marker = widget.receipt.marker;
    if (marker != null && widget.receipt != oldWidget.receipt) _play(oldWidget.receipt, marker);
  }

  Future<void> _play(MotionReceipt from, String marker) async {
    final instant = isMotionReduced(context);
    // Step through skipped states so the ticks always draw in order.
    for (final r in MotionReceipt.values) {
      if (r.index <= from.index || r.marker == null || r.index > widget.receipt.index) continue;
      await _controller.play(r.marker!, instant: instant);
    }
  }

  @override
  Widget build(BuildContext context) {
    final marker = widget.receipt.marker;
    final palette = MotionPalette.of(context).copyWith(ink: widget.color, accent: const Color(0xFF7DD8FF));
    return Semantics(
      label: switch (widget.receipt) {
        MotionReceipt.sending => MotionLabels.of(context).sending,
        MotionReceipt.sent => MotionLabels.of(context).sent,
        MotionReceipt.delivered => MotionLabels.of(context).delivered,
        MotionReceipt.read => MotionLabels.of(context).read,
      },
      child: SizedBox(
        width: 21,
        height: 14,
        child: marker == null
            ? Icon(Icons.schedule_rounded, size: 12, color: widget.color.withValues(alpha: .7))
            : OverflowBox(
                maxWidth: 30,
                maxHeight: 20,
                child: MotionLottie(
                  MotionAsset.receipt,
                  controller: _controller,
                  size: 20,
                  palette: palette,
                  initialMarker: marker,
                  initialAtEnd: true,
                ),
              ),
      ),
    );
  }
}

class _ReactionRoute extends PopupRoute<String> {
  _ReactionRoute({
    required this.barrierLabel,
    required this.anchor,
    required this.isMe,
    required this.reactions,
    required this.current,
  });

  final Rect anchor;
  final bool isMe;
  final List<String> reactions;
  final String? current;

  @override
  Color? get barrierColor => Colors.black.withValues(alpha: .12);

  @override
  bool get barrierDismissible => true;

  @override
  final String barrierLabel;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 520);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 160);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    final size = MediaQuery.sizeOf(context);
    const item = 46.0;
    final width = reactions.length * item + 12;
    final left = (isMe ? anchor.right - width : anchor.left)
        .clamp(12.0, math.max(12.0, size.width - 12 - width))
        .toDouble();
    final top = math.max(MediaQuery.paddingOf(context).top + 8, anchor.top - item - 18);
    final scheme = Theme.of(context).colorScheme;
    final panel = CurvedAnimation(parent: animation, curve: MotionSpringCurve.snappy, reverseCurve: Curves.easeIn);
    return Stack(
      children: [
        Positioned(
          left: left,
          top: top,
          child: ScaleTransition(
            scale: panel,
            alignment: isMe ? Alignment.bottomRight : Alignment.bottomLeft,
            child: Material(
              color: scheme.surfaceContainerHigh,
              elevation: 10,
              shadowColor: Colors.black45,
              borderRadius: BorderRadius.circular(item),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (i, emoji) in reactions.indexed)
                      _ReactionChip(
                        emoji: emoji,
                        selected: emoji == current,
                        size: item,
                        animation: CurvedAnimation(
                          parent: animation,
                          curve: Interval(.06 * i, math.min(1, .5 + .06 * i), curve: MotionSpringCurve.bouncy),
                        ),
                        onTap: () => Navigator.of(context).pop(emoji),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ReactionChip extends StatelessWidget {
  const _ReactionChip({
    required this.emoji,
    required this.selected,
    required this.size,
    required this.animation,
    required this.onTap,
  });

  final String emoji;
  final bool selected;
  final double size;
  final Animation<double> animation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: emoji,
    child: MotionPressable(
      scale: 1.3,
      moment: null,
      onTap: onTap,
      child: ScaleTransition(
        scale: animation,
        child: Container(
          width: size - 6,
          height: size - 6,
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected ? Theme.of(context).colorScheme.primaryContainer : null,
          ),
          child: Text(emoji, style: const TextStyle(fontSize: 24)),
        ),
      ),
    ),
  );
}

/// Bouncing dots in a bubble, shown while the other person types.
class MotionTypingIndicator extends StatelessWidget {
  const MotionTypingIndicator({super.key, this.visible = true});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 460),
        reverseDuration: const Duration(milliseconds: 180),
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: ScaleTransition(
            scale: CurvedAnimation(parent: a, curve: MotionSpringCurve.snappy),
            alignment: Alignment.bottomLeft,
            child: child,
          ),
        ),
        child: visible
            ? Semantics(
                key: const ValueKey('typing'),
                label: MotionLabels.of(context).typing,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                      bottomRight: Radius.circular(20),
                      bottomLeft: Radius.circular(6),
                    ),
                  ),
                  child: MotionLottie(
                    MotionAsset.typing,
                    loop: 'loop',
                    size: 24,
                    palette: MotionPalette.of(context).copyWith(ink: scheme.onSurfaceVariant),
                  ),
                ),
              )
            : const SizedBox.shrink(key: ValueKey('idle')),
      ),
    );
  }
}
