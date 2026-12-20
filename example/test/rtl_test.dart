import 'package:flutter_test/flutter_test.dart';
import 'package:lottie_motion_kit/lottie_motion_kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

Widget rtl(Widget child) => app(
  Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(body: Center(child: child)),
  ),
);

/// The texts under [root] in the order they appear on screen.
String onScreen(WidgetTester tester, Finder root) {
  final texts = find.descendant(of: root, matching: find.byType(Text)).evaluate().toList();
  final placed = [
    for (final e in texts)
      (tester.getCenter(find.byElementPredicate((other) => other == e)).dx, (e.widget as Text).data!),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  return placed.map((p) => p.$2).join();
}

/// The number a counter shows: resting digit columns read left to right.
String digits(WidgetTester tester, Finder counter) {
  final columns = find.descendant(of: counter, matching: find.byType(ClipRect)).evaluate().toList();
  final placed = [
    for (final e in columns)
      () {
        final column = find.byElementPredicate((other) => other == e);
        final top = find.descendant(of: column, matching: find.byType(Text)).first;
        return (tester.getCenter(column).dx, tester.widget<Text>(top).data!);
      }(),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  return placed.map((p) => p.$2).join();
}

void main() {
  testWidgets('counter digits read left to right', (tester) async {
    await tester.pumpWidget(rtl(const MotionCounter(value: 1234)));
    expect(digits(tester, find.byType(MotionCounter)), '1234');
  });

  testWidgets('counter puts an Arabic suffix after the number in reading order', (tester) async {
    await tester.pumpWidget(rtl(const MotionCounter(value: 12, suffix: ' ريال')));
    final suffix = tester.getCenter(find.text(' ريال')).dx;
    final number = tester.getCenter(find.byType(ClipRect).first).dx;
    expect(suffix, lessThan(number));
    expect(digits(tester, find.byType(MotionCounter)), '12');
  });

  testWidgets('countdown keeps minutes before seconds', (tester) async {
    await tester.pumpWidget(rtl(const MotionCountdown(duration: Duration(seconds: 83))));
    final counters = find.byType(MotionCounter);
    expect(tester.getCenter(counters.first).dx, lessThan(tester.getCenter(counters.last).dx));
  });

  testWidgets('PIN pad keys keep phone order', (tester) async {
    await tester.pumpWidget(rtl(MotionPinPad(onCompleted: (_) async => true)));
    expect(tester.getCenter(find.text('1')).dx, lessThan(tester.getCenter(find.text('3')).dx));
  });

  testWidgets('one-time code reads left to right', (tester) async {
    final controller = TextEditingController(text: '1234');
    addTearDown(controller.dispose);
    await tester.pumpWidget(rtl(MotionOtpField(length: 4, controller: controller)));
    await tester.pump(const Duration(seconds: 1));
    expect(onScreen(tester, find.byType(MotionOtpField)), '1234');
  });

  testWidgets('rating selects the star that is tapped', (tester) async {
    final picked = <int>[];
    await tester.pumpWidget(rtl(MotionRating(value: 0, onChanged: picked.add, size: 40)));
    final corner = tester.getTopRight(find.byType(MotionRating));
    await tester.tapAt(corner + const Offset(-4, 20));
    await tester.tapAt(corner + const Offset(-196, 20));
    expect(picked, [1, 5]);
  });

  testWidgets('tab highlight sits under the selected tab', (tester) async {
    await tester.pumpWidget(
      rtl(
        MotionTabBar(
          tabs: const [MotionTab.home(), MotionTab.search(), MotionTab.chat()],
          currentIndex: 0,
          onTap: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final pill = find.descendant(of: find.byType(AnimatedAlign), matching: find.byType(Container));
    expect(tester.getCenter(pill).dx, moreOrLessEquals(tester.getCenter(find.text('Home')).dx, epsilon: 1));
  });

  testWidgets('stepper line fills from the start side', (tester) async {
    await tester.pumpWidget(rtl(const MotionStepper(steps: ['a', 'b'], current: 1)));
    await tester.pumpAndSettle();
    final fills = tester.widgetList<FractionallySizedBox>(find.byType(FractionallySizedBox));
    expect(fills, isNotEmpty);
    final alignments = tester
        .widgetList<Container>(find.descendant(of: find.byType(MotionStepper), matching: find.byType(Container)))
        .map((c) => c.alignment?.resolve(TextDirection.rtl))
        .whereType<Alignment>()
        .where((a) => a.x != 0);
    expect(alignments.map((a) => a.x), everyElement(1));
  });

  testWidgets('swipe to delete shows the bin on the revealed side', (tester) async {
    await tester.pumpWidget(
      rtl(
        MotionSwipeToDelete(key: const ValueKey('row'), onDelete: () {}, child: const SizedBox(height: 60, width: 400)),
      ),
    );
    final gesture = await tester.startGesture(tester.getCenter(find.byType(MotionSwipeToDelete)));
    await gesture.moveBy(const Offset(40, 0));
    await gesture.moveBy(const Offset(60, 0));
    await tester.pump();
    expect(
      tester.getCenter(find.byIcon(Icons.delete_outline_rounded)).dx,
      lessThan(tester.getCenter(find.byType(MotionSwipeToDelete)).dx),
    );
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('collapsed search bar shows a tappable search button', (tester) async {
    final opened = <bool>[];
    await tester.pumpWidget(rtl(MotionSearchBar(onOpenChanged: opened.add)));
    await tester.tap(find.byIcon(Icons.search), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(opened, [true]);
  });

  testWidgets('FAB menu actions stay on screen', (tester) async {
    await tester.pumpWidget(
      app(
        Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            floatingActionButton: MotionFabMenu(
              actions: [MotionFabAction(icon: Icons.edit, label: 'Write a note', onPressed: () {})],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    final screen = tester.view.physicalSize.width / tester.view.devicePixelRatio;
    final label = tester.getRect(find.text('Write a note'));
    expect(label.left, greaterThanOrEqualTo(0));
    expect(label.right, lessThanOrEqualTo(screen));
  });

  testWidgets('collapsed header title clears the leading button', (tester) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      app(
        Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: CustomScrollView(
              controller: scroll,
              slivers: const [
                MotionCollapsingHeader(title: 'Title', background: SizedBox(), leading: BackButton()),
                SliverToBoxAdapter(child: SizedBox(height: 2000)),
              ],
            ),
          ),
        ),
      ),
    );
    scroll.jumpTo(600);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Title')).overlaps(tester.getRect(find.byType(BackButton))), isFalse);
  });
}
