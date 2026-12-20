import 'dart:math' as math;

import 'package:flutter/rendering.dart' show OverScrollHeaderStretchConfiguration;
import 'package:material_ui/material_ui.dart';

import 'assets.dart';
import 'effects.dart';
import 'haptics.dart';
import 'labels.dart';
import 'motion_lottie.dart';

/// A list whose first screen of items cascades in, and whose later items
/// (scrolled to or loaded) slide in as they appear. Items animate once.
class MotionStaggeredList extends StatefulWidget {
  const MotionStaggeredList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.controller,
    this.padding,
    this.physics,
    this.shrinkWrap = false,
    this.footer,
    this.stagger = const Duration(milliseconds: 45),
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final ScrollController? controller;
  final EdgeInsetsGeometry? padding;
  final ScrollPhysics? physics;
  final bool shrinkWrap;

  /// Built after the last item, e.g. a [MotionLoadMore].
  final Widget? footer;
  final Duration stagger;

  @override
  State<MotionStaggeredList> createState() => _MotionStaggeredListState();
}

class _MotionStaggeredListState extends State<MotionStaggeredList> {
  final _seen = <int>{};
  bool _firstScreen = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _firstScreen = false);
  }

  @override
  Widget build(BuildContext context) => ListView.builder(
    controller: widget.controller,
    padding: widget.padding,
    physics: widget.physics,
    shrinkWrap: widget.shrinkWrap,
    itemCount: widget.itemCount + (widget.footer == null ? 0 : 1),
    itemBuilder: (context, i) {
      if (i == widget.itemCount) return widget.footer!;
      final first = _seen.add(i);
      return MotionEntrance(
        animate: first,
        delay: _firstScreen ? widget.stagger * math.min(i, 12) : Duration.zero,
        offset: const Offset(0, 28),
        child: widget.itemBuilder(context, i),
      );
    },
  );
}

/// A sliver header with a parallax [background] that collapses into a
/// pinned toolbar, its title gliding from large to small. Pull down past the
/// top to zoom the background.
class MotionCollapsingHeader extends StatelessWidget {
  const MotionCollapsingHeader({
    super.key,
    required this.title,
    required this.background,
    this.expandedHeight = 280,
    this.leading,
    this.actions = const [],
  });

  final String title;
  final Widget background;
  final double expandedHeight;
  final Widget? leading;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => SliverPersistentHeader(
    pinned: true,
    delegate: _HeaderDelegate(this, MediaQuery.paddingOf(context).top, Theme.of(context)),
  );
}

class _HeaderDelegate extends SliverPersistentHeaderDelegate {
  _HeaderDelegate(this.header, this.topPadding, this.theme);

  final MotionCollapsingHeader header;
  final double topPadding;
  final ThemeData theme;

  @override
  double get minExtent => topPadding + kToolbarHeight;

  @override
  double get maxExtent => math.max(minExtent, topPadding + header.expandedHeight);

  @override
  OverScrollHeaderStretchConfiguration get stretchConfiguration => OverScrollHeaderStretchConfiguration();

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final range = maxExtent - minExtent;
    final t = (shrinkOffset / range).clamp(0.0, 1.0);
    final bar = ((t - .72) / .28).clamp(0.0, 1.0);
    final scheme = theme.colorScheme;
    final fg = Color.lerp(Colors.white, scheme.onSurface, bar)!;
    final hasLeading = header.leading != null;
    return LayoutBuilder(
      builder: (context, box) {
        final height = box.maxHeight;
        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: -shrinkOffset * .5,
              height: math.max(height, maxExtent),
              child: header.background,
            ),
            Opacity(
              opacity: 1 - bar,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x33000000), Color(0x00000000), Color(0x8C000000)],
                    stops: [0, .4, 1],
                  ),
                ),
              ),
            ),
            Opacity(
              opacity: bar,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.surface,
                  border: Border(
                    bottom: BorderSide(color: scheme.outlineVariant.withValues(alpha: bar)),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              start: (hasLeading ? 20 + 36 * t : 20),
              end: 20 + header.actions.length * 48.0 * t,
              bottom: 20 + (kToolbarHeight / 2 - 13 - 20) * t,
              child: Text(
                header.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w800,
                  fontSize: 32 - 12 * t,
                  shadows: [Shadow(color: Colors.black.withValues(alpha: .3 * (1 - bar)), blurRadius: 12)],
                ),
              ),
            ),
            Positioned(
              top: topPadding,
              left: 4,
              right: 4,
              height: kToolbarHeight,
              child: IconTheme(
                data: IconThemeData(color: fg),
                child: Row(children: [?header.leading, const Spacer(), ...header.actions]),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  bool shouldRebuild(_HeaderDelegate old) => old.header != header || old.topPadding != topPadding || old.theme != theme;
}

/// A back-to-top button that springs in once [controller] scrolls past
/// [threshold], and glides the list back up.
class MotionScrollToTop extends StatefulWidget {
  const MotionScrollToTop({super.key, required this.controller, this.threshold = 600});

  final ScrollController controller;
  final double threshold;

  @override
  State<MotionScrollToTop> createState() => _MotionScrollToTopState();
}

class _MotionScrollToTopState extends State<MotionScrollToTop> {
  bool _show = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_sync);
  }

  @override
  void didUpdateWidget(MotionScrollToTop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller.removeListener(_sync);
      widget.controller.addListener(_sync);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_sync);
    super.dispose();
  }

  void _sync() {
    final c = widget.controller;
    final show = c.hasClients && c.offset > widget.threshold;
    if (show != _show) setState(() => _show = show);
  }

  void _top() {
    final c = widget.controller;
    MotionFeedback.fire(context, MotionMoment.tap);
    if (isMotionReduced(context)) return c.jumpTo(0);
    if (c.offset > 2400) c.jumpTo(1200);
    c.animateTo(0, duration: const Duration(milliseconds: 560), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: _show ? 1 : 0,
    duration: Duration(milliseconds: _show ? 520 : 200),
    curve: _show ? MotionSpringCurve.bouncy : Curves.easeInCubic,
    child: FloatingActionButton.small(
      heroTag: null,
      tooltip: MotionLabels.of(context).backToTop,
      onPressed: _show ? _top : null,
      child: const Icon(Icons.arrow_upward_rounded),
    ),
  );
}

/// Infinite-scroll footer. Put it after the last item (see
/// [MotionStaggeredList.footer]); when it's built it calls [onLoad] and shows
/// bouncing dots, and once [hasMore] is false it shows [endLabel]. If [onLoad]
/// throws, it shows a [retryLabel] button.
class MotionLoadMore extends StatefulWidget {
  const MotionLoadMore({
    super.key,
    required this.hasMore,
    required this.onLoad,
    this.endLabel = 'You’re all caught up',
    this.retryLabel = 'Try again',
  });

  final bool hasMore;
  final Future<void> Function() onLoad;
  final String endLabel, retryLabel;

  @override
  State<MotionLoadMore> createState() => _MotionLoadMoreState();
}

class _MotionLoadMoreState extends State<MotionLoadMore> {
  bool _loading = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void didUpdateWidget(MotionLoadMore oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hasMore && !oldWidget.hasMore) WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted || _loading || !widget.hasMore) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      await widget.onLoad();
    } catch (error, stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack, library: 'lottie_motion_kit'));
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return SizedBox(
      height: 76,
      child: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          child: widget.hasMore && _failed
              ? TextButton(key: const ValueKey('retry'), onPressed: _load, child: Text(widget.retryLabel))
              : widget.hasMore
              ? Semantics(
                  key: const ValueKey('loading'),
                  label: MotionLabels.of(context).loadingMore,
                  child: const MotionLottie(MotionAsset.dots, loop: 'loop', size: 36),
                )
              : Row(
                  key: const ValueKey('end'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_outline_rounded, size: 18, color: style?.color),
                    const SizedBox(width: 8),
                    Text(widget.endLabel, style: style),
                  ],
                ),
        ),
      ),
    );
  }
}
