import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'effects.dart';
import 'assets.dart';
import 'controller.dart';
import 'motion_lottie.dart';
import 'navigation.dart' show motionEmphasized;
import 'palette.dart';
import 'labels.dart';

class MotionOnboardingPage {
  const MotionOnboardingPage({required this.asset, required this.title, required this.body});

  final MotionAsset asset;
  final String title, body;
}

/// Swipeable onboarding. Each illustration builds in as its page slides
/// into view, following the finger, then idles with a gentle loop.
class MotionOnboarding extends StatefulWidget {
  const MotionOnboarding({
    super.key,
    required this.pages,
    required this.onDone,
    this.nextLabel = 'Next',
    this.doneLabel = 'Get started',
    this.skipLabel = 'Skip',
  });

  final List<MotionOnboardingPage> pages;
  final VoidCallback onDone;
  final String nextLabel, doneLabel, skipLabel;

  @override
  State<MotionOnboarding> createState() => _MotionOnboardingState();
}

class _MotionOnboardingState extends State<MotionOnboarding> {
  final _pages = PageController();
  late final _scenes = [for (final _ in widget.pages) MotionController()];
  double _page = 0;
  int _settled = 0;

  bool get _reduce => isMotionReduced(context);

  @override
  void initState() {
    super.initState();
    _pages.addListener(_onScroll);
    _scenes.first.ready.then((_) async {
      if (!mounted) return;
      await _scenes.first.play('enter', instant: _reduce);
      if (mounted && _settled == 0 && !_reduce) _scenes.first.loop('idle');
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _onScroll() {
    final page = _pages.page ?? 0;
    for (final (i, scene) in _scenes.indexed) {
      final d = (page - i).abs();
      if (d < 1 && scene.isReady) scene.seek('enter', _reduce ? 1 : 1 - d);
    }
    setState(() => _page = page);
  }

  bool _onScrollEnd(ScrollEndNotification n) {
    final i = (_pages.page ?? 0).round();
    _settled = i;
    if (!_reduce) _scenes[i].loop('idle');
    return false;
  }

  void _next() {
    final last = widget.pages.length - 1;
    if (_page.round() >= last) {
      widget.onDone();
    } else {
      _pages.nextPage(duration: const Duration(milliseconds: 520), curve: motionEmphasized);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = MotionPalette.of(context);
    final last = widget.pages.length - 1;
    final onLast = _page > last - .5;
    return SafeArea(
      child: Column(
        children: [
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: AnimatedOpacity(
              opacity: onLast ? 0 : 1,
              duration: const Duration(milliseconds: 200),
              child: TextButton(onPressed: onLast ? null : widget.onDone, child: Text(widget.skipLabel)),
            ),
          ),
          Expanded(
            child: NotificationListener<ScrollEndNotification>(
              onNotification: _onScrollEnd,
              child: PageView.builder(
                controller: _pages,
                itemCount: widget.pages.length,
                itemBuilder: (context, i) {
                  final page = widget.pages[i];
                  final offset = _page - i;
                  final d = offset.abs().clamp(0.0, 1.0);
                  return LayoutBuilder(
                    builder: (context, box) => Column(
                      children: [
                        Expanded(
                          child: Center(
                            child: MotionLottie(
                              page.asset,
                              controller: _scenes[i],
                              size: math.min(320, math.min(box.maxWidth * .84, box.maxHeight)),
                            ),
                          ),
                        ),
                        Transform.translate(
                          offset: Offset(-offset * 90, 0),
                          child: Opacity(
                            opacity: 1 - d,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 32),
                              child: Column(
                                children: [
                                  Text(
                                    page.title,
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.headlineSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -.3,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    page.body,
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
            child: Row(
              children: [
                Semantics(
                  label: MotionLabels.of(context).page(_page.round() + 1, widget.pages.length),
                  child: Row(
                    children: [
                      for (var i = 0; i <= last; i++)
                        Builder(
                          builder: (context) {
                            final near = 1 - (_page - i).abs().clamp(0.0, 1.0);
                            return Container(
                              width: 8 + 18 * near,
                              height: 8,
                              margin: const EdgeInsets.only(right: 6),
                              decoration: BoxDecoration(
                                color: Color.lerp(palette.muted, palette.accent, near),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: _next,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 52),
                    padding: const EdgeInsets.symmetric(horizontal: 26),
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: SizeTransition(sizeFactor: a, axis: Axis.horizontal, child: child),
                    ),
                    child: Text(onLast ? widget.doneLabel : widget.nextLabel, key: ValueKey(onLast)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
