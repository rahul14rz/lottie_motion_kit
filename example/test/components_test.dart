import 'dart:ui' show CheckedState;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lottie_motion_kit/lottie_motion_kit.dart';
import 'package:motion_kit_example/gallery.dart';
import 'package:motion_kit_example/main.dart';

import 'support.dart';

/// Pumps [build] inside a StatefulBuilder and hands back its setState.
Future<void> pumpStateful(WidgetTester tester, Widget Function(BuildContext context, StateSetter set) build) async {
  await tester.pumpWidget(app(Scaffold(body: StatefulBuilder(builder: build))));
  await load(tester);
}

bool? flag(WidgetTester tester, Finder f, String name) {
  final flags = tester.getSemantics(f).flagsCollection;
  return switch (name) {
    'checked' => flags.isChecked == CheckedState.isTrue,
    'toggled' => flags.isToggled.toBoolOrNull(),
    _ => throw ArgumentError(name),
  };
}

void main() {
  group('forms', () {
    testWidgets('checkbox toggles from its label and reports checked', (tester) async {
      var value = false;
      await pumpStateful(
        tester,
        (context, set) => Center(
          child: MotionCheckbox(value: value, label: const Text('Remember me'), onChanged: (v) => set(() => value = v)),
        ),
      );
      await tester.tap(find.text('Remember me'));
      await settle(tester, const Duration(milliseconds: 600));
      expect(value, isTrue);
      expect(flag(tester, find.byType(MotionCheckbox), 'checked'), isTrue);
    });

    testWidgets('password eye reveals and hides the text', (tester) async {
      await pumpStateful(tester, (_, _) => const Padding(padding: EdgeInsets.all(20), child: MotionPasswordField()));
      bool obscured() => tester.widget<TextField>(find.byType(TextField)).obscureText;
      expect(obscured(), isTrue);
      await tester.tap(find.bySemanticsLabel('Show password'));
      await settle(tester, const Duration(milliseconds: 600));
      expect(obscured(), isFalse);
      await tester.tap(find.bySemanticsLabel('Hide password'));
      await settle(tester, const Duration(milliseconds: 600));
      expect(obscured(), isTrue);
    });

    testWidgets('one-time code completes once all digits are in, ignoring letters', (tester) async {
      String? done;
      await pumpStateful(tester, (_, _) => Center(child: MotionOtpField(onCompleted: (v) => done = v)));
      await tester.enterText(find.byType(TextField), '12a3');
      await tester.pump();
      expect(done, isNull);
      expect(find.text('3'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '123456');
      await settle(tester, const Duration(milliseconds: 500));
      expect(done, '123456');
    });

    testWidgets('search bar opens into a field and closes', (tester) async {
      final opened = <bool>[];
      await pumpStateful(
        tester,
        (_, _) => Center(
          child: SizedBox(width: 320, child: MotionSearchBar(onOpenChanged: opened.add)),
        ),
      );
      await tester.tap(find.byTooltip('Search'));
      await settle(tester, const Duration(milliseconds: 600));
      expect(opened, [true]);
      await tester.tap(find.byTooltip('Close search'));
      await settle(tester, const Duration(milliseconds: 600));
      expect(opened, [true, false]);
    });
  });

  group('gestures, menus, sheets', () {
    testWidgets('swipe to delete removes the row, undo brings it back', (tester) async {
      var items = ['Alpha', 'Beta'];
      await pumpStateful(
        tester,
        (context, set) => Column(
          children: [
            for (final item in items)
              MotionSwipeToDelete(
                key: ValueKey(item),
                onDelete: () => set(() => items = [...items]..remove(item)),
                onUndo: () => set(() => items = [...items, item]),
                child: ListTile(title: Text(item)),
              ),
          ],
        ),
      );
      await tester.drag(find.text('Alpha'), const Offset(-600, 0));
      await settle(tester, const Duration(seconds: 1));
      expect(items, ['Beta']);
      expect(find.text('Deleted'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await settle(tester, const Duration(seconds: 5));
      expect(items, ['Beta', 'Alpha']);
      expect(find.text('Deleted'), findsNothing);
    });

    testWidgets('long-press opens the context menu and runs an action', (tester) async {
      var picked = '';
      await pumpStateful(
        tester,
        (_, _) => Center(
          child: MotionContextMenu(
            actions: [
              MotionMenuAction(label: 'Share', onSelected: () => picked = 'share'),
              MotionMenuAction(label: 'Delete', destructive: true, onSelected: () => picked = 'delete'),
            ],
            child: const SizedBox(width: 160, height: 100, child: Text('Card')),
          ),
        ),
      );
      await tester.longPress(find.text('Card'));
      await settle(tester, const Duration(milliseconds: 700));
      expect(find.text('Delete'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await settle(tester, const Duration(milliseconds: 700));
      expect(picked, 'delete');
      expect(find.text('Share'), findsNothing);
    });

    testWidgets('sheet and dialog open and close', (tester) async {
      await pumpStateful(
        tester,
        (context, set) => Column(
          children: [
            TextButton(
              onPressed: () => showMotionSheet<void>(context: context, builder: (_) => const Text('In sheet')),
              child: const Text('sheet'),
            ),
            TextButton(
              onPressed: () => showMotionDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  content: TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close dialog')),
                ),
              ),
              child: const Text('dialog'),
            ),
          ],
        ),
      );
      await tester.tap(find.text('sheet'));
      await settle(tester, const Duration(seconds: 1));
      expect(find.text('In sheet'), findsOneWidget);
      await tester.tapAt(const Offset(20, 20));
      await settle(tester, const Duration(seconds: 1));
      expect(find.text('In sheet'), findsNothing);

      await tester.tap(find.text('dialog'));
      await settle(tester, const Duration(seconds: 1));
      await tester.tap(find.text('Close dialog'));
      await settle(tester, const Duration(seconds: 1));
      expect(find.text('Close dialog'), findsNothing);
    });
  });

  group('lists', () {
    testWidgets('staggered list loads more at the end, then says so', (tester) async {
      var count = 10, loads = 0;
      await pumpStateful(
        tester,
        (context, set) => MotionStaggeredList(
          itemCount: count,
          itemBuilder: (_, i) => SizedBox(height: 80, child: Text('Item $i')),
          footer: MotionLoadMore(
            hasMore: count < 20,
            onLoad: () async {
              loads++;
              set(() => count += 10);
            },
          ),
        ),
      );
      await settle(tester, const Duration(seconds: 1));
      expect(find.text('Item 0'), findsOneWidget);
      await tester.fling(find.byType(Scrollable), const Offset(0, -3000), 4000);
      await settle(tester, const Duration(seconds: 2));
      await tester.fling(find.byType(Scrollable), const Offset(0, -3000), 4000);
      await settle(tester, const Duration(seconds: 2));
      expect(loads, 1);
      expect(find.text('Item 19'), findsOneWidget);
      expect(find.text('You’re all caught up'), findsOneWidget);
    });
  });

  group('chat', () {
    testWidgets('long-press a bubble to react; receipts are announced', (tester) async {
      String? reaction;
      await pumpStateful(
        tester,
        (context, set) => Center(
          child: MotionMessageBubble(
            isMe: true,
            receipt: MotionReceipt.read,
            reaction: reaction,
            onReact: (r) => set(() => reaction = r),
            child: const Text('Hello'),
          ),
        ),
      );
      expect(find.bySemanticsLabel(RegExp(r'\bread\b')), findsOneWidget);
      await tester.longPress(find.text('Hello'));
      await settle(tester, const Duration(milliseconds: 800));
      await tester.tap(find.text('😂'));
      await settle(tester, const Duration(milliseconds: 800));
      expect(reaction, '😂');
      expect(find.text('😂'), findsOneWidget); // shown on the bubble
    });
  });

  group('numbers', () {
    testWidgets('counter, rating and stepper expose their values', (tester) async {
      var rating = 2;
      await pumpStateful(
        tester,
        (context, set) => Column(
          children: [
            const MotionCounter(value: 12480.5, prefix: r'$', fractionDigits: 2),
            MotionRating(value: rating, onChanged: (v) => set(() => rating = v)),
            const MotionStepper(steps: ['Cart', 'Pay', 'Done'], current: 1),
          ],
        ),
      );
      expect(find.bySemanticsLabel(r'$12,480.50'), findsOneWidget);
      expect(tester.getSemantics(find.bySemanticsLabel('Rating')).value, '2 of 5');
      await tester.tapAt(tester.getTopRight(find.byType(MotionRating)) + const Offset(-4, 10));
      await settle(tester, const Duration(seconds: 1));
      expect(rating, 5);
      expect(find.bySemanticsLabel('Pay, step 2 of 3, current'), findsOneWidget);
    });

    testWidgets('countdown reaches zero and calls back once', (tester) async {
      var done = 0;
      await pumpStateful(
        tester,
        (_, _) => Center(
          child: MotionCountdown(duration: const Duration(seconds: 3), onDone: () => done++),
        ),
      );
      await settle(tester, const Duration(seconds: 4));
      expect(done, 1);
    });
  });

  group('shopping', () {
    testWidgets('quantity stops at its limits', (tester) async {
      var qty = 1;
      await pumpStateful(
        tester,
        (context, set) => Center(
          child: MotionQuantity(value: qty, max: 3, onChanged: (v) => set(() => qty = v)),
        ),
      );
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.bySemanticsLabel('Increase'));
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(qty, 3);
      await settle(tester, const Duration(milliseconds: 500));
    });

    for (final ok in [true, false]) {
      testWidgets('payment ${ok ? 'succeeds' : 'is declined'}', (tester) async {
        bool? result;
        await pumpStateful(
          tester,
          (_, _) => Center(
            child: MotionPayment(
              pay: () => Future<bool>.delayed(const Duration(seconds: 1), () => ok),
              onDone: (v) => result = v,
            ),
          ),
        );
        expect(find.text('Processing payment…'), findsOneWidget);
        await settle(tester, const Duration(seconds: 5));
        expect(result, ok);
        expect(find.text(ok ? 'Payment complete' : 'Card declined'), findsOneWidget);
      });
    }
  });

  group('security', () {
    testWidgets('PIN pad rejects a wrong PIN and accepts the right one', (tester) async {
      var unlocked = 0;
      await pumpStateful(
        tester,
        (_, _) => Center(
          child: MotionPinPad(onCompleted: (pin) async => pin == '1234', onSuccess: () => unlocked++),
        ),
      );
      Future<void> type(String pin) async {
        for (final d in pin.split('')) {
          await tester.tap(find.text(d));
          await tester.pump(const Duration(milliseconds: 80));
        }
      }

      await type('1111');
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.bySemanticsLabel('Wrong PIN'), findsOneWidget);
      await settle(tester, const Duration(seconds: 1));
      expect(find.bySemanticsLabel('0 of 4 digits entered'), findsOneWidget);
      await type('1234');
      await settle(tester, const Duration(seconds: 1));
      expect(unlocked, 1);
    });

    testWidgets('biometric scans, then reports the result', (tester) async {
      final results = <bool>[];
      await pumpStateful(
        tester,
        (_, _) => Center(
          child: MotionBiometric(
            authenticate: () => Future<bool>.delayed(const Duration(milliseconds: 800), () => true),
            onResult: results.add,
          ),
        ),
      );
      await tester.tap(find.bySemanticsLabel('Touch to unlock'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.bySemanticsLabel('Scanning…'), findsOneWidget);
      await settle(tester, const Duration(seconds: 3));
      expect(results, [true]);
      expect(find.bySemanticsLabel('Verified'), findsOneWidget);
    });
  });

  group('system and rewards', () {
    testWidgets('status view shows its copy and action', (tester) async {
      var taps = 0;
      await tester.pumpWidget(app(Scaffold(body: MotionStatusView.notFound(onAction: () => taps++))));
      await load(tester);
      await settle(tester, const Duration(seconds: 1));
      expect(find.text('Page not found'), findsOneWidget);
      await tester.tap(find.text('Go home'));
      expect(taps, 1);
    });

    testWidgets('theme switch reveals the new theme from the button', (tester) async {
      var dark = false;
      late StateSetter set;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return MaterialApp(
              themeMode: dark ? ThemeMode.dark : ThemeMode.light,
              darkTheme: ThemeData.dark(),
              builder: (context, child) => MotionThemeReveal(child: child!),
              home: Scaffold(
                body: Center(
                  child: Builder(
                    builder: (context) => MotionThemeSwitch(isDark: dark, onChanged: (v) => set(() => dark = v)),
                  ),
                ),
              ),
            );
          },
        ),
      );
      await load(tester);
      await tester.runAsync(() async {
        await tester.tap(find.byType(MotionThemeSwitch));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await settle(tester, const Duration(seconds: 1));
      expect(dark, isTrue);
      expect(flag(tester, find.byType(MotionThemeSwitch), 'toggled'), isTrue);
    });

    testWidgets('reward dialog celebrates and closes', (tester) async {
      await pumpStateful(
        tester,
        (context, set) => TextButton(
          onPressed: () => MotionReward.show(context, kind: MotionRewardKind.badge, title: 'Early bird'),
          child: const Text('reward'),
        ),
      );
      await tester.tap(find.text('reward'));
      await load(tester);
      await settle(tester, const Duration(seconds: 1));
      expect(find.text('Early bird'), findsOneWidget);
      expect(find.byWidgetPredicate((w) => w is MotionLottie && w.asset == MotionAsset.confetti), findsOneWidget);
      await tester.tap(find.text('Nice!'));
      await settle(tester, const Duration(seconds: 4));
      expect(find.text('Early bird'), findsNothing);
    });
  });

  group('haptics and sound', () {
    testWidgets('a moment fires its haptic pattern and the sound hook', (tester) async {
      final haptics = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments);
        return null;
      });
      final sounds = <MotionMoment>[];
      await tester.pumpWidget(
        app(
          MotionTheme(
            onSound: sounds.add,
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () => MotionFeedback.fire(context, MotionMoment.success),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(sounds, [MotionMoment.success]);
      expect(haptics.length, greaterThanOrEqualTo(2)); // success is a double tap
      for (final m in MotionMoment.values) {
        expect(m.assetKey, startsWith('packages/lottie_motion_kit/sounds/'));
      }
    });
  });

  testWidgets('every gallery page opens and closes cleanly', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MotionKitDemo(startAt: Stage.app));
    await load(tester);
    await tester.tap(find.text('All components'));
    await load(tester);
    await settle(tester, const Duration(seconds: 1));
    for (final (title, _, _, _) in GalleryPage.pages) {
      await tester.scrollUntilVisible(find.text(title), 200, scrollable: find.byType(Scrollable).last);
      await tester.tap(find.text(title));
      await load(tester);
      await settle(tester, const Duration(seconds: 2));
      expect(tester.takeException(), isNull, reason: title);
      await tester.pageBack();
      await settle(tester, const Duration(seconds: 1));
    }
  });
}
