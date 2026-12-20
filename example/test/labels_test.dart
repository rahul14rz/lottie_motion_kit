import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie_motion_kit/lottie_motion_kit.dart';
import 'package:material_ui/material_ui.dart';

final _labels = MotionLabels(
  backToTop: 'x-top',
  chart: 'x-chart',
  chartSummary: (points, latest) => 'x-chart $points $latest',
  close: 'x-close',
  closeSearch: 'x-closeSearch',
  complete: 'x-complete',
  darkMode: 'x-dark',
  delete: 'x-delete',
  delivered: 'x-delivered',
  dismissMenu: 'x-dismissMenu',
  dismissReactions: 'x-dismissReactions',
  hidePassword: 'x-hide',
  loading: 'x-loading',
  loadingMore: 'x-more',
  page: (page, count) => 'x-page $page $count',
  pause: 'x-pause',
  pinProgress: (entered, length) => 'x-pin $entered $length',
  play: 'x-play',
  rating: 'x-rating',
  ratingValue: (value, count) => 'x-value $value $count',
  read: 'x-read',
  recordVoiceNote: 'x-record',
  refreshing: 'x-refreshing',
  secondsLeft: (seconds) => 'x-seconds $seconds',
  sending: 'x-sending',
  sent: 'x-sent',
  showActions: 'x-actions',
  showPassword: 'x-show',
  stepperStep: (title, number, count, state) => 'x-step $title $number $count ${state.name}',
  stopRecording: 'x-stop',
  timeLeft: 'x-time',
  timelineStep: (title, state) => 'x-line $title ${state.name}',
  typing: 'x-typing',
  voiceNote: 'x-voice',
  wrongPin: 'x-wrong',
);

/// The scope sits above the navigator, as the documentation recommends.
Widget translated(Widget child) => MaterialApp(
  builder: (context, navigator) => MotionLabelsScope(labels: _labels, child: navigator!),
  home: Scaffold(body: Center(child: child)),
);

/// Every label, value, hint and tooltip in the semantics tree, as one string.
String spoken(WidgetTester tester) {
  final words = <String>[];
  void visit(SemanticsNode node) {
    final data = node.getSemanticsData();
    words.addAll([data.label, data.value, data.increasedValue, data.decreasedValue, data.tooltip]);
    for (final id in data.customSemanticsActionIds ?? const <int>[]) {
      final action = CustomSemanticsAction.getAction(id)!;
      words.addAll([action.label ?? '', action.hint ?? '']);
    }
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!);
  return words.join(' | ');
}

void main() {
  Future<void> says(WidgetTester tester, Widget child, List<String> expected) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(translated(child));
    await tester.pump(const Duration(seconds: 1));
    final all = spoken(tester);
    for (final words in expected) {
      expect(all, contains(words));
    }
    handle.dispose();
  }

  testWidgets('numbers and steps', (tester) async {
    await says(tester, const MotionRating(value: 2, onChanged: null), ['x-rating', 'x-value 2 5', 'x-value 3 5']);
    await says(tester, const MotionCountdown(duration: Duration(seconds: 30)), ['x-time', 'x-seconds 29']);
    await says(tester, const MotionStepper(steps: ['a', 'b'], current: 1), [
      'x-step a 1 2 done',
      'x-step b 2 2 current',
    ]);
    await says(
      tester,
      const MotionOrderTimeline(steps: [MotionTimelineStep('a'), MotionTimelineStep('b')], current: 0),
      ['x-line a current', 'x-line b upcoming'],
    );
    await says(tester, const MotionLineChart(values: [1, 2]), ['x-chart 2 2.0']);
    await says(tester, const MotionLineChart(values: []), ['x-chart']);
    await says(tester, const MotionProgress(progress: 1), ['x-complete']);
  });

  testWidgets('media and chat', (tester) async {
    await says(tester, MotionPlayPauseButton(playing: false, onChanged: (_) {}), ['x-play']);
    await says(tester, MotionPlayPauseButton(playing: true, onChanged: (_) {}), ['x-pause']);
    await says(tester, const MotionWaveform(samples: [.5, 1]), ['x-voice']);
    await says(tester, const MotionRecordButton(), ['x-record']);
    await tester.tap(find.byType(MotionRecordButton));
    await says(tester, const MotionRecordButton(), ['x-stop']);
    await says(tester, const MotionTypingIndicator(), ['x-typing']);
    for (final (receipt, word) in [
      (MotionReceipt.sending, 'x-sending'),
      (MotionReceipt.sent, 'x-sent'),
      (MotionReceipt.delivered, 'x-delivered'),
      (MotionReceipt.read, 'x-read'),
    ]) {
      await says(
        tester,
        MotionMessageBubble(key: ValueKey(word), isMe: true, receipt: receipt, child: const Text('hi')),
        [word],
      );
    }
  });

  testWidgets('forms, security and system', (tester) async {
    await says(tester, const MotionPasswordField(), ['x-show']);
    await tester.tap(find.bySemanticsLabel('x-show'));
    await says(tester, const MotionPasswordField(), ['x-hide']);
    await tester.pumpWidget(translated(const MotionSearchBar()));
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    await says(tester, const MotionSearchBar(), ['x-closeSearch']);
    await says(tester, MotionPinPad(onCompleted: (_) async => false), ['x-pin 0 4', 'x-delete']);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('1'));
    }
    await tester.pump();
    final handle = tester.ensureSemantics();
    await tester.pump(const Duration(milliseconds: 100));
    expect(spoken(tester), contains('x-wrong'));
    handle.dispose();
    await tester.pump(const Duration(seconds: 1));
    await says(tester, MotionThemeSwitch(isDark: false, onChanged: (_) {}), ['x-dark']);
    await says(tester, const MotionSkeleton(child: SizedBox.square(dimension: 40)), ['x-loading']);
    await says(tester, MotionSplash(ready: Future<void>.value(), onFinished: () {}), ['x-loading']);
    await says(tester, MotionLoadMore(hasMore: true, onLoad: () async {}), ['x-more']);
    await says(
      tester,
      const MotionOnboarding(
        pages: [MotionOnboardingPage(asset: MotionAsset.onboardSecure, title: 't', body: 'b')],
        onDone: _noop,
      ),
      ['x-page 1 1'],
    );
  });

  testWidgets('routes and overlays', (tester) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await says(tester, MotionScrollToTop(controller: scroll), ['x-top']);

    await says(tester, MotionContextMenu(actions: const [], child: const Text('hold')), []);
    expect(
      tester.widgetList<Semantics>(find.byType(Semantics)).map((s) => s.properties.hintOverrides?.onLongPressHint),
      contains('x-actions'),
    );
    await tester.longPress(find.text('hold'));
    await tester.pumpAndSettle();
    expect(ModalRoute.of(tester.element(find.byType(BackdropFilter)))!.barrierLabel, 'x-dismissMenu');
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    await tester.pumpWidget(translated(MotionMessageBubble(isMe: true, onReact: (_) {}, child: const Text('react'))));
    await tester.pumpAndSettle();
    await tester.longPress(find.text('react'));
    await tester.pumpAndSettle();
    expect(ModalRoute.of(tester.element(find.text('👍')))!.barrierLabel, 'x-dismissReactions');
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      translated(
        const MotionPhoto(
          tag: 'p',
          child: ColoredBox(color: Colors.blue, child: SizedBox.square(dimension: 80)),
        ),
      ),
    );
    await tester.tap(find.byType(MotionPhoto));
    await tester.pumpAndSettle();
    expect(find.byTooltip('x-close'), findsOneWidget);
    await tester.tap(find.byTooltip('x-close'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      translated(
        MotionFabMenu(
          actions: [MotionFabAction(icon: Icons.edit, label: 'a', onPressed: _noop)],
        ),
      ),
    );
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.byTooltip('x-close'), findsOneWidget);
  });

  testWidgets('a colour override does not reset the labels', (tester) async {
    await says(tester, const MotionTheme(palette: MotionPalette(), child: MotionTypingIndicator()), ['x-typing']);
  });

  testWidgets('buttons tell screen readers whether they are enabled', (tester) async {
    final handle = tester.ensureSemantics();
    for (final (widget, enabled) in [
      (const MotionPlayPauseButton(playing: false, onChanged: null), false),
      (MotionPlayPauseButton(playing: false, onChanged: (_) {}), true),
      (const MotionIconButton.send(onPressed: null), false),
      (MotionIconButton.send(onPressed: _noop), true),
    ]) {
      await tester.pumpWidget(translated(widget));
      expect(
        tester.getSemantics(find.byWidget(widget)),
        matchesSemantics(
          isButton: true,
          hasEnabledState: true,
          isEnabled: enabled,
          hasTapAction: enabled,
          label: widget is MotionPlayPauseButton ? 'x-play' : 'Send',
        ),
      );
    }
    handle.dispose();
  });
}

void _noop() {}
