import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:material_ui/material_ui.dart';

import 'assets.dart';
import 'controller.dart';
import 'effects.dart';
import 'haptics.dart';
import 'labels.dart';
import 'motion_lottie.dart';
import 'widgets.dart';

/// Sun/moon toggle. Under a [MotionThemeReveal], the new theme spreads out
/// from the button in a growing circle.
class MotionThemeSwitch extends StatelessWidget {
  const MotionThemeSwitch({super.key, required this.isDark, required this.onChanged, this.size = 48});

  final bool isDark;
  final ValueChanged<bool> onChanged;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    toggled: isDark,
    label: MotionLabels.of(context).darkMode,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        MotionFeedback.fire(context, isDark ? MotionMoment.toggleOff : MotionMoment.toggleOn);
        final box = context.findRenderObject()! as RenderBox;
        final center = box.localToGlobal(box.size.center(Offset.zero));
        final reveal = MotionThemeReveal.maybeOf(context);
        reveal != null ? reveal.reveal(center, () => onChanged(!isDark)) : onChanged(!isDark);
      },
      child: SizedBox.square(
        dimension: size,
        child: OverflowBox(
          maxWidth: size * 1.4,
          maxHeight: size * 1.4,
          child: MotionStateIcon(
            asset: MotionAsset.themeToggle,
            value: isDark,
            onMarker: 'dark',
            offMarker: 'light',
            size: size * 1.4,
          ),
        ),
      ),
    ),
  );
}

/// Wrap your app (e.g. in `MaterialApp.builder`) so theme changes can be
/// revealed in a circle from a point instead of cross-fading.
class MotionThemeReveal extends StatefulWidget {
  const MotionThemeReveal({super.key, required this.child});

  final Widget child;

  static MotionThemeRevealState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<MotionThemeRevealState>();

  @override
  State<MotionThemeReveal> createState() => MotionThemeRevealState();
}

class MotionThemeRevealState extends State<MotionThemeReveal> with SingleTickerProviderStateMixin {
  final _boundary = GlobalKey();
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 720));
  ui.Image? _old;
  Offset _center = Offset.zero;

  /// Snapshots the screen, runs [change] (which should switch the theme),
  /// then uncovers the new theme from [center] (global coordinates).
  Future<void> reveal(Offset center, VoidCallback change) async {
    final boundary = _boundary.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null || isMotionReduced(context) || _c.isAnimating || boundary.debugNeedsPaint) {
      change();
      return;
    }
    final ui.Image image;
    try {
      image = await boundary.toImage(pixelRatio: MediaQuery.devicePixelRatioOf(context));
    } catch (_) {
      change();
      return;
    }
    if (!mounted) return image.dispose();
    final origin = (context.findRenderObject()! as RenderBox).globalToLocal(center);
    setState(() {
      _old = image;
      _center = origin;
    });
    change();
    await _c.forward(from: 0);
    if (!mounted) return;
    setState(() => _old = null);
    image.dispose();
  }

  @override
  void dispose() {
    _c.dispose();
    _old?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.topLeft,
    textDirection: TextDirection.ltr,
    children: [
      RepaintBoundary(key: _boundary, child: widget.child),
      if (_old case final old?)
        Positioned.fill(
          child: IgnorePointer(
            child: LayoutBuilder(
              builder: (context, box) {
                final size = box.biggest;
                final far = [
                  Offset.zero,
                  Offset(size.width, 0),
                  Offset(0, size.height),
                  Offset(size.width, size.height),
                ].map((c) => (c - _center).distance).reduce(math.max);
                return AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) => ClipPath(
                    clipper: _Hole(_center, far * Curves.easeInOutCubic.transform(_c.value)),
                    child: RawImage(image: old, fit: BoxFit.fill, width: size.width, height: size.height),
                  ),
                );
              },
            ),
          ),
        ),
    ],
  );
}

class _Hole extends CustomClipper<Path> {
  _Hole(this.center, this.radius);

  final Offset center;
  final double radius;

  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addOval(Rect.fromCircle(center: center, radius: radius));

  @override
  bool shouldReclip(_Hole old) => old.radius != radius || old.center != center;
}

/// A full empty or error state: looping illustration, title, message and an
/// optional action, cascading in.
class MotionStatusView extends StatelessWidget {
  const MotionStatusView({
    super.key,
    required this.asset,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  const MotionStatusView.noResults({
    super.key,
    this.title = 'No results',
    this.message = 'Try a different word or check the spelling.',
    this.actionLabel,
    this.onAction,
  }) : asset = MotionAsset.noResults;

  const MotionStatusView.notFound({
    super.key,
    this.title = 'Page not found',
    this.message = 'This link may be broken or the page was moved.',
    this.actionLabel = 'Go home',
    this.onAction,
  }) : asset = MotionAsset.notFound;

  const MotionStatusView.update({
    super.key,
    this.title = 'Update available',
    this.message = 'A new version is ready with fixes and improvements.',
    this.actionLabel = 'Update now',
    this.onAction,
  }) : asset = MotionAsset.update;

  const MotionStatusView.maintenance({
    super.key,
    this.title = 'Back soon',
    this.message = 'We’re doing some maintenance. Please check again in a few minutes.',
    this.actionLabel,
    this.onAction,
  }) : asset = MotionAsset.maintenance;

  const MotionStatusView.offline({
    super.key,
    this.title = 'You’re offline',
    this.message = 'Check your connection and try again.',
    this.actionLabel = 'Retry',
    this.onAction,
  }) : asset = MotionAsset.offline;

  const MotionStatusView.empty({
    super.key,
    this.title = 'Nothing here yet',
    this.message = 'Things you save will show up here.',
    this.actionLabel,
    this.onAction,
  }) : asset = MotionAsset.emptyState;

  /// Any asset with a `loop` marker.
  final MotionAsset asset;
  final String title;
  final String? message, actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MotionEntrance(
              offset: const Offset(0, 12),
              child: ExcludeSemantics(child: MotionLottie(asset, loop: 'loop', size: 200)),
            ),
            const SizedBox(height: 12),
            MotionEntrance(
              delay: const Duration(milliseconds: 90),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            if (message case final message?)
              MotionEntrance(
                delay: const Duration(milliseconds: 150),
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
              ),
            if (actionLabel != null && onAction != null)
              MotionEntrance(
                delay: const Duration(milliseconds: 210),
                child: Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: FilledButton(onPressed: onAction, child: Text(actionLabel!)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// What a [MotionPermission] screen asks for.
enum MotionPermissionKind {
  location(MotionAsset.location, 'drop', 'loop'),
  camera(MotionAsset.camera, 'enter', 'idle'),
  notifications(MotionAsset.bell, 'ring', null);

  const MotionPermissionKind(this.asset, this.intro, this.loop);
  final MotionAsset asset;
  final String intro;
  final String? loop;
}

/// A pre-permission screen: explain why before the system prompt appears.
class MotionPermission extends StatefulWidget {
  const MotionPermission({
    super.key,
    required this.kind,
    required this.title,
    required this.message,
    required this.onAllow,
    this.onLater,
    this.allowLabel = 'Allow',
    this.laterLabel = 'Not now',
  });

  final MotionPermissionKind kind;
  final String title, message, allowLabel, laterLabel;
  final VoidCallback onAllow;
  final VoidCallback? onLater;

  @override
  State<MotionPermission> createState() => _MotionPermissionState();
}

class _MotionPermissionState extends State<MotionPermission> {
  final _controller = MotionController();
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _play();
  }

  Future<void> _play() async {
    final instant = isMotionReduced(context);
    await _controller.play(widget.kind.intro, instant: instant);
    if (widget.kind.loop case final loop? when mounted && !instant) _controller.loop(loop);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 12, 28, 20),
        child: Column(
          children: [
            const Spacer(),
            ExcludeSemantics(
              child: MotionLottie(
                widget.kind.asset,
                controller: _controller,
                size: widget.kind == MotionPermissionKind.notifications ? 180 : 240,
              ),
            ),
            const SizedBox(height: 20),
            MotionEntrance(
              delay: const Duration(milliseconds: 220),
              child: Text(
                widget.title,
                textAlign: TextAlign.center,
                style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            MotionEntrance(
              delay: const Duration(milliseconds: 290),
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  widget.message,
                  textAlign: TextAlign.center,
                  style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            ),
            const Spacer(),
            MotionEntrance(
              delay: const Duration(milliseconds: 360),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                  onPressed: () {
                    MotionFeedback.fire(context, MotionMoment.select);
                    widget.onAllow();
                  },
                  child: Text(widget.allowLabel),
                ),
              ),
            ),
            if (widget.onLater case final later?)
              MotionEntrance(
                delay: const Duration(milliseconds: 420),
                child: TextButton(onPressed: later, child: Text(widget.laterLabel)),
              ),
          ],
        ),
      ),
    );
  }
}
