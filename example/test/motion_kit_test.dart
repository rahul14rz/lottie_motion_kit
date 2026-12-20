import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lottie_motion_kit/lottie_motion_kit.dart';
import 'package:motion_kit_example/main.dart';

import 'support.dart';

const markers = <MotionAsset, List<String>>{
  MotionAsset.splash: ['intro', 'outro'],
  MotionAsset.success: ['play'],
  MotionAsset.error: ['play'],
  MotionAsset.emptyState: ['loop'],
  MotionAsset.spinner: ['loop'],
  MotionAsset.dots: ['loop'],
  MotionAsset.pullRefresh: ['pull', 'release', 'refreshing', 'done', 'failed'],
  MotionAsset.like: ['like', 'unlike'],
  MotionAsset.bookmark: ['save', 'unsave'],
  MotionAsset.toggle: ['on', 'off'],
  MotionAsset.bell: ['ring'],
  MotionAsset.send: ['send'],
  MotionAsset.tabHome: ['select', 'deselect'],
  MotionAsset.tabSearch: ['select', 'deselect'],
  MotionAsset.tabChat: ['select', 'deselect'],
  MotionAsset.tabProfile: ['select', 'deselect'],
  MotionAsset.offline: ['loop'],
  MotionAsset.progress: ['progress', 'complete'],
  MotionAsset.copied: ['copy', 'reset'],
  MotionAsset.addToCart: ['add'],
  MotionAsset.onboardDiscover: ['enter', 'idle'],
  MotionAsset.onboardConnect: ['enter', 'idle'],
  MotionAsset.onboardSecure: ['enter', 'idle'],
  MotionAsset.confetti: ['burst'],
  MotionAsset.checkbox: ['check', 'uncheck'],
  MotionAsset.passwordEye: ['hide', 'show'],
  MotionAsset.typing: ['loop'],
  MotionAsset.receipt: ['sent', 'delivered', 'read'],
  MotionAsset.playPause: ['pause', 'play'],
  MotionAsset.record: ['start', 'loop', 'stop'],
  MotionAsset.star: ['rate', 'unrate'],
  MotionAsset.payment: ['processing', 'success', 'declined'],
  MotionAsset.coupon: ['apply'],
  MotionAsset.fingerprint: ['scan', 'success', 'fail'],
  MotionAsset.lock: ['unlock', 'lock'],
  MotionAsset.themeToggle: ['dark', 'light'],
  MotionAsset.location: ['drop', 'loop'],
  MotionAsset.camera: ['enter', 'idle'],
  MotionAsset.noResults: ['loop'],
  MotionAsset.notFound: ['loop'],
  MotionAsset.update: ['loop'],
  MotionAsset.maintenance: ['loop'],
  MotionAsset.streak: ['ignite', 'loop'],
  MotionAsset.badge: ['unlock'],
  MotionAsset.levelUp: ['play'],
};

void main() {
  testWidgets('every asset loads with its markers', (tester) async {
    expect(markers.keys.toSet(), MotionAsset.values.toSet());
    final controllers = {for (final a in MotionAsset.values) a: MotionController()};
    await tester.pumpWidget(
      app(Wrap(children: [for (final a in MotionAsset.values) MotionLottie(a, controller: controllers[a], size: 30)])),
    );
    await load(tester);
    for (final MapEntry(key: asset, value: names) in markers.entries) {
      expect(controllers[asset]!.isReady, isTrue, reason: '$asset');
      for (final name in names) {
        expect(
          controllers[asset]!.marker(name).end,
          greaterThan(controllers[asset]!.marker(name).start),
          reason: '$asset $name',
        );
      }
    }
  });

  testWidgets('frame sheet renders in Flutter (golden)', (tester) async {
    tester.view.physicalSize = Size(1080, MotionAsset.values.length * 120.0 + 20);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const steps = [0.0, .12, .25, .4, .55, .75, 1.0];
    final rows = {
      for (final a in MotionAsset.values) a: [for (final _ in steps) MotionController()],
    };
    await tester.pumpWidget(
      app(
        Scaffold(
          body: RepaintBoundary(
            key: const Key('sheet'),
            child: ColoredBox(
              color: Colors.white,
              child: Column(
                children: [
                  for (final MapEntry(key: asset, value: cs) in rows.entries)
                    Row(
                      children: [
                        for (final c in cs)
                          Container(
                            width: 150,
                            height: 116,
                            margin: const EdgeInsets.all(2),
                            color: const Color(0xFFF7F8FA),
                            child: Center(child: MotionLottie(asset, controller: c, size: 108)),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await load(tester);
    for (final cs in rows.values) {
      for (final (i, c) in cs.indexed) {
        c.jumpTo(steps[i] * .999);
      }
    }
    await tester.pump();
    await expectLater(find.byKey(const Key('sheet')), matchesGoldenFile('goldens/frames.png'));
  });

  testWidgets('palette recolours fills and strokes', (tester) async {
    final c = MotionController();
    await tester.pumpWidget(
      app(
        Center(
          child: RepaintBoundary(
            key: const Key('t'),
            child: MotionLottie(MotionAsset.toggle, controller: c, size: 88),
          ),
        ),
        palette: const MotionPalette(accent: Color(0xFFFF0000)),
      ),
    );
    await load(tester);
    c.seek('on', 1);
    await tester.pump();
    await expectLater(find.byKey(const Key('t')), matchesGoldenFile('goldens/toggle_red.png'));
  });

  testWidgets('switch plays on/off and exposes toggled semantics', (tester) async {
    var value = false;
    await tester.pumpWidget(
      app(
        StatefulBuilder(
          builder: (context, setState) => Center(
            child: MotionSwitch(value: value, semanticLabel: 'Alerts', onChanged: (v) => setState(() => value = v)),
          ),
        ),
      ),
    );
    await load(tester);
    expect(tester.getSemantics(find.byType(MotionSwitch)).flagsCollection.isToggled.toBoolOrNull(), isFalse);
    await tester.tap(find.byType(MotionSwitch));
    await tester.pumpAndSettle();
    expect(value, isTrue);
    expect(tester.getSemantics(find.byType(MotionSwitch)).flagsCollection.isToggled.toBoolOrNull(), isTrue);
  });

  testWidgets('Like and Save expose their enabled state', (tester) async {
    void onChanged(bool value) {}

    for (final enabled in [true, false]) {
      final callback = enabled ? onChanged : null;
      await tester.pumpWidget(
        app(
          Column(
            children: [
              MotionIconToggle.like(value: false, onChanged: callback),
              MotionIconToggle.bookmark(value: true, onChanged: callback),
            ],
          ),
        ),
      );

      for (final label in ['Like', 'Save']) {
        final node = tester.getSemantics(find.bySemanticsLabel(label));
        expect(node.flagsCollection.isEnabled.toBoolOrNull(), enabled, reason: label);
      }
    }
  });

  for (final physics in [const ClampingScrollPhysics(), const BouncingScrollPhysics()]) {
    for (final fails in [false, true]) {
      testWidgets('pull to refresh, ${physics.runtimeType}, ${fails ? 'failing' : 'succeeding'}', (tester) async {
        var calls = 0;
        final done = Completer<void>();
        await tester.pumpWidget(
          app(
            Scaffold(
              body: MotionRefresh(
                onRefresh: () {
                  calls++;
                  return done.future;
                },
                child: ListView(
                  physics: AlwaysScrollableScrollPhysics(parent: physics),
                  children: [for (var i = 0; i < 30; i++) SizedBox(height: 60, child: Text('Row $i'))],
                ),
              ),
            ),
          ),
        );
        await load(tester);

        await tester.drag(find.text('Row 2'), const Offset(0, 60)); // too short
        await tester.pumpAndSettle();
        expect(calls, 0);

        await tester.drag(find.text('Row 2'), const Offset(0, 320));
        await tester.pump(); // bouncing physics reports the release on the next frame
        await tester.pump(const Duration(milliseconds: 400));
        expect(calls, 1);
        expect(find.bySemanticsLabel('Refreshing'), findsOneWidget);
        await tester.pump(const Duration(seconds: 2));
        fails ? done.completeError(Exception('offline')) : done.complete();
        await settle(tester);
        if (fails) expect(tester.takeException(), isException);
        expect(find.bySemanticsLabel('Refreshing'), findsNothing);
      });
    }
  }

  testWidgets('tab bar selects tabs with semantics', (tester) async {
    var index = 0;
    await tester.pumpWidget(
      app(
        StatefulBuilder(
          builder: (context, setState) => Scaffold(
            bottomNavigationBar: MotionTabBar(
              currentIndex: index,
              onTap: (i) => setState(() => index = i),
              tabs: const [MotionTab.home(), MotionTab.search(), MotionTab.chat(), MotionTab.profile()],
            ),
          ),
        ),
      ),
    );
    await load(tester);
    await tester.tap(find.text('Messages'));
    await settle(tester, const Duration(seconds: 1));
    expect(index, 2);
    expect(tester.getSemantics(find.bySemanticsLabel('Messages')).flagsCollection.isSelected.toBoolOrNull(), isTrue);
    expect(tester.getSemantics(find.bySemanticsLabel('Home')).flagsCollection.isSelected.toBoolOrNull(), isFalse);
  });

  testWidgets('fab menu opens, runs an action, and closes', (tester) async {
    var tapped = '';
    await tester.pumpWidget(
      app(
        Scaffold(
          floatingActionButton: MotionFabMenu(
            actions: [
              MotionFabAction(icon: Icons.photo, label: 'Photo', onPressed: () => tapped = 'photo'),
              MotionFabAction(icon: Icons.edit, label: 'Note', onPressed: () => tapped = 'note'),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Note'), findsNothing);
    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Note'), findsOneWidget);
    await tester.tap(find.byTooltip('Note'));
    await tester.pumpAndSettle();
    expect(tapped, 'note');
    expect(find.text('Note'), findsNothing);
  });

  testWidgets('container transform opens and returns to the card', (tester) async {
    await tester.pumpWidget(
      app(
        Scaffold(
          body: Center(
            child: SizedBox(
              width: 220,
              child: MotionContainer(
                closedBuilder: (context, open) => ListTile(title: const Text('Card'), onTap: open),
                openBuilder: (context, close) => Scaffold(
                  body: Center(
                    child: TextButton(onPressed: close, child: const Text('Close detail')),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Card'));
    await tester.pump(); // the incoming route is offstage for its first frame
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Close detail'), findsOneWidget); // mid-flight
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close detail'));
    await tester.pumpAndSettle();
    expect(find.text('Close detail'), findsNothing);
    final card = tester.widget<Visibility>(
      find.ancestor(of: find.text('Card'), matching: find.byType(Visibility)).first,
    );
    expect(card.visible, isTrue);
  });

  testWidgets('skeleton reveals content', (tester) async {
    var loading = true;
    late StateSetter set;
    await tester.pumpWidget(
      app(
        StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return Scaffold(
              body: MotionReveal(loading: loading, skeleton: const SkeletonListTile(), child: const Text('Loaded')),
            );
          },
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SkeletonBox), findsWidgets);
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    set(() => loading = false);
    await tester.pump(); // switcher starts here
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.text('Loaded'), findsOneWidget);
    expect(find.byType(SkeletonBox), findsNothing);
  });

  testWidgets('progress completes once at 100%', (tester) async {
    var completed = 0;
    var progress = 0.0;
    late StateSetter set;
    await tester.pumpWidget(
      app(
        StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return Center(
              child: MotionProgress(progress: progress, onComplete: () => completed++),
            );
          },
        ),
      ),
    );
    await load(tester);
    set(() => progress = .5);
    await settle(tester, const Duration(milliseconds: 500));
    expect(tester.getSemantics(find.byType(MotionProgress)).value, '50%');
    set(() => progress = 1);
    await settle(tester, const Duration(seconds: 1));
    set(() => progress = 1);
    await settle(tester, const Duration(milliseconds: 300));
    expect(completed, 1);
  });

  testWidgets('toast shows and leaves; celebration overlay cleans up', (tester) async {
    await tester.pumpWidget(
      app(
        Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                TextButton(onPressed: () => MotionToast.show(context, 'Saved'), child: const Text('toast')),
                TextButton(onPressed: () => MotionCelebration.show(context), child: const Text('party')),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('toast'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Saved'), findsOneWidget);
    await settle(tester, const Duration(seconds: 3));
    expect(find.text('Saved'), findsNothing);

    await tester.tap(find.text('party'));
    await load(tester);
    expect(find.byWidgetPredicate((w) => w is MotionLottie && w.asset == MotionAsset.confetti), findsOneWidget);
    await settle(tester, const Duration(seconds: 4));
    expect(find.byWidgetPredicate((w) => w is MotionLottie && w.asset == MotionAsset.confetti), findsNothing);
  });

  testWidgets('demo app: splash -> onboarding -> tabs', (tester) async {
    await tester.pumpWidget(const MotionKitDemo());
    await load(tester);
    await settle(tester, const Duration(seconds: 4));
    expect(find.text('Find what you love'), findsOneWidget);
    await tester.fling(find.text('Find what you love'), const Offset(-400, 0), 1500);
    await load(tester);
    await settle(tester, const Duration(seconds: 1));
    expect(find.text('Bring your people'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await settle(tester, const Duration(seconds: 1));
    expect(find.text('Get started'), findsOneWidget);
    await tester.tap(find.text('Get started'));
    await load(tester);
    await settle(tester, const Duration(seconds: 1));
    expect(find.text('Motion Kit'), findsOneWidget);
    await tester.tap(find.text('Search'));
    await settle(tester, const Duration(seconds: 3));
    expect(find.text('Ava Chen'), findsOneWidget);
  });
}
