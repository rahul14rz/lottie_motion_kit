import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie_motion_kit/lottie_motion_kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('countdown keeps real time when animations are disabled', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    var done = false;
    await tester.pumpWidget(
      app(
        Scaffold(
          body: MotionCountdown(duration: const Duration(seconds: 10), onDone: () => done = true),
        ),
      ),
    );
    await tester.pump();

    await tester.pump(const Duration(seconds: 9));
    expect(done, isFalse);
    await tester.pump(const Duration(seconds: 2));
    expect(done, isTrue);
  });

  testWidgets('tabs can be activated by a screen reader', (tester) async {
    final handle = tester.ensureSemantics();
    int? tapped;
    await tester.pumpWidget(
      app(
        Scaffold(
          body: MotionTabBar(
            tabs: const [MotionTab.home(), MotionTab.search()],
            currentIndex: 0,
            onTap: (i) => tapped = i,
          ),
        ),
      ),
    );
    await load(tester);

    final node = tester.getSemantics(find.bySemanticsLabel('Search'));
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    tester.platformDispatcher.onSemanticsActionEvent!(
      SemanticsActionEvent(type: SemanticsAction.tap, nodeId: node.id, viewId: tester.view.viewId),
    );
    await tester.pump();
    expect(tapped, 1);
    handle.dispose();
  });

  testWidgets('tapping anywhere on a star selects that star', (tester) async {
    final picked = <int>[];
    await tester.pumpWidget(
      app(
        Scaffold(
          body: Center(child: MotionRating(value: 0, onChanged: picked.add, size: 40)),
        ),
      ),
    );
    final origin = tester.getTopLeft(find.byType(MotionRating));

    for (var star = 0; star < 5; star++) {
      await tester.tapAt(origin + Offset(star * 40 + 4, 20));
      await tester.tapAt(origin + Offset(star * 40 + 36, 20));
    }

    expect(picked, [1, 1, 2, 2, 3, 3, 4, 4, 5, 5]);
  });

  testWidgets('PIN pad accepts another try after the check throws', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      app(
        Scaffold(
          body: MotionPinPad(
            onCompleted: (_) async {
              calls++;
              throw StateError('offline');
            },
          ),
        ),
      ),
    );
    Future<void> enter() async {
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.text('1'));
        await tester.pump();
      }
      await settle(tester, const Duration(seconds: 1));
    }

    await enter();
    expect(tester.takeException(), isStateError);
    await enter();
    expect(tester.takeException(), isStateError);
    expect(calls, 2);
  });

  testWidgets('splash finishes when ready fails', (tester) async {
    var finished = false;
    final ready = Future<void>.delayed(const Duration(seconds: 1), () => throw StateError('init'));
    await tester.pumpWidget(
      app(
        Scaffold(
          body: MotionSplash(ready: ready, onFinished: () => finished = true),
        ),
      ),
    );
    await load(tester);
    await settle(tester, const Duration(seconds: 6));

    expect(tester.takeException(), isStateError);
    expect(finished, isTrue);
  });

  testWidgets('splash handles a ready that fails during the intro', (tester) async {
    var finished = false;
    final ready = Future<void>.delayed(const Duration(milliseconds: 10), () => throw StateError('init'));
    await tester.pumpWidget(
      app(
        Scaffold(
          body: MotionSplash(ready: ready, onFinished: () => finished = true),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 20));
    await load(tester);
    await settle(tester, const Duration(seconds: 6));

    expect(tester.takeException(), isStateError);
    expect(finished, isTrue);
  });

  testWidgets('load more offers a retry after onLoad throws', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      app(
        Scaffold(
          body: MotionLoadMore(
            hasMore: true,
            onLoad: () async {
              if (++calls == 1) throw StateError('offline');
            },
          ),
        ),
      ),
    );
    await settle(tester, const Duration(seconds: 1));
    expect(tester.takeException(), isStateError);

    await tester.tap(find.text('Try again'));
    await settle(tester, const Duration(seconds: 1));
    expect(calls, 2);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('iOS Reduce Motion holds looping animations still', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final controller = MotionController();
    await tester.pumpWidget(
      app(
        Scaffold(
          body: MotionLottie(MotionAsset.spinner, controller: controller, loop: 'loop', size: 48),
        ),
      ),
    );
    await load(tester);

    expect(controller.isReady, isTrue);
    expect(controller.isAnimating, isFalse);
  });
}
