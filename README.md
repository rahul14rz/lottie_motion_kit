# lottie_motion_kit

45 Lottie animations, 14 UI sounds, and Flutter widgets for navigation, loading, feedback, onboarding, forms, gestures, sheets, lists, chat, media, numbers, shopping, security, system screens and rewards. The animations follow your app theme.

[Watch the bookmark, pull-to-refresh, and success animations](https://raw.githubusercontent.com/rahul14rz/lottie_motion_kit/main/media/motion-preview-animated.webp)

## Install

Add the package to your Flutter app.

```sh
flutter pub add lottie_motion_kit
```

## Quick start

Replace `lib/main.dart` in a Flutter app with this example to see the loading animation.

```dart
import 'package:flutter/widgets.dart';
import 'package:lottie_motion_kit/lottie_motion_kit.dart';

void main() {
  runApp(
    const Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: Color(0xFFFFFFFF),
        child: Center(
          child: MotionLottie(
            MotionAsset.spinner,
            loop: 'loop',
            size: 64,
            palette: MotionPalette(),
          ),
        ),
      ),
    ),
  );
}
```

## Widget examples

```dart
import 'package:lottie_motion_kit/lottie_motion_kit.dart';

// Micro-interactions
MotionIconToggle.like(value: liked, onChanged: (v) => setState(() => liked = v));
MotionIconToggle.bookmark(value: saved, onChanged: (v) => setState(() => saved = v));
MotionSwitch(value: alerts, onChanged: (v) => setState(() => alerts = v));
MotionIconButton.send(onPressed: send);
MotionIconButton.bell(onPressed: openInbox, controller: bell); // bell.play('ring') on a new notification

// Loaders and states
const MotionLottie(MotionAsset.spinner, loop: 'loop', size: 48);
const MotionLottie(MotionAsset.success, autoplay: 'play', size: 120);
const MotionLottie(MotionAsset.emptyState, loop: 'loop', size: 160);

// Pull to refresh: wrap any vertical scrollable
MotionRefresh(onRefresh: reload, child: ListView(physics: const AlwaysScrollableScrollPhysics(), ...));

// Launch: plays the intro, waits for `ready`, then plays the outro
MotionSplash(ready: bootstrap(), onFinished: () => router.go('/home'));

// Navigation
MotionTabBar(
  currentIndex: tab,
  onTap: (i) => setState(() => tab = i),
  tabs: const [MotionTab.home(), MotionTab.search(), MotionTab.chat(), MotionTab.profile()],
);
Navigator.push(context, MotionPageRoute(builder: (_) => const DetailPage()));
MotionContainer(                                   // card expands into a page
  closedBuilder: (context, open) => ListTile(title: const Text('Order #2041'), onTap: open),
  openBuilder: (context, close) => const OrderPage(),
);
MotionFabMenu(actions: [MotionFabAction(icon: Icons.edit, label: 'Note', onPressed: newNote)]);

// Loading content
MotionReveal(loading: isLoading, skeleton: const SkeletonListTile(), child: content);

// Feedback
MotionProgress(progress: bytes / total, onComplete: openFile);
MotionIconButton.copy(onPressed: () => Clipboard.setData(ClipboardData(text: code)));
MotionIconButton.addToCart(onPressed: addItem);
MotionToast.show(context, 'Saved to your library');              // or kind: MotionToastKind.error / copied / offline
const MotionLottie(MotionAsset.offline, loop: 'loop', size: 160);

// Onboarding and celebration
MotionOnboarding(onDone: finish, pages: const [
  MotionOnboardingPage(asset: MotionAsset.onboardDiscover, title: 'Find what you love', body: '...'),
  MotionOnboardingPage(asset: MotionAsset.onboardConnect, title: 'Bring your people', body: '...'),
  MotionOnboardingPage(asset: MotionAsset.onboardSecure, title: 'Private by default', body: '...'),
]);
MotionCelebration.show(context);

// Forms
MotionCheckbox(value: agreed, onChanged: (v) => setState(() => agreed = v), label: const Text('I agree'));
MotionPasswordField(decoration: InputDecoration(labelText: 'Password', errorText: error)); // shakes when errorText appears
MotionOtpField(onCompleted: verify, error: wrongCode);   // paste or type; autofill-ready
MotionSearchBar(hintText: 'Search photos', onChanged: search);
MotionShake(trigger: failedAttempts, child: form);       // shake anything when trigger changes
MotionPressable(onTap: open, child: card);               // press-down scale with haptic

// Gestures, menus, sheets
MotionSwipeToDelete(key: ValueKey(item.id), onDelete: () => remove(item), onUndo: () => restore(item), child: tile);
MotionReorderableList(itemCount: items.length, onReorder: move, itemBuilder: (context, i) => tile(i)); // items need keys
MotionContextMenu(actions: [MotionMenuAction(label: 'Share', icon: Icons.ios_share, onSelected: share)], child: card);
MotionMenuButton(actions: actions, child: const Icon(Icons.more_horiz));
showMotionSheet(context: context, builder: (_) => const ShareSheet());
showMotionDialog(context: context, builder: (_) => const ConfirmDialog());
MotionToast.show(context, 'Archived', actionLabel: 'Undo', onAction: unarchive);

// Lists
MotionStaggeredList(itemCount: n, itemBuilder: build, footer: MotionLoadMore(hasMore: more, onLoad: fetchNext));
CustomScrollView(slivers: [MotionCollapsingHeader(title: 'Lisbon', background: photo), ...]);
MotionScrollToTop(controller: scroll);                    // as a floatingActionButton

// Chat
MotionMessageBubble(isMe: true, time: '9:41', receipt: MotionReceipt.read, reaction: r, onReact: setReaction, child: Text(text));
MotionTypingIndicator(visible: otherIsTyping);

// Media
MotionPlayPauseButton(playing: playing, onChanged: (v) => v ? player.play() : player.pause());
MotionWaveform(samples: peaks, progress: position, onSeek: seek);
MotionRecordButton(onStart: recorder.start, onStop: recorder.stop);
MotionPhoto(tag: photo.id, child: Image.network(photo.url));  // tap for the full-screen viewer

// Numbers and data
MotionCounter(value: balance, prefix: r'$', fractionDigits: 2);
MotionLineChart(values: weekly, label: (i, v) => 'Day ${i + 1}: $v');
MotionRating(value: stars, onChanged: rate);
MotionStepper(steps: const ['Cart', 'Address', 'Payment'], current: step);
MotionCountdown(duration: const Duration(seconds: 30), onDone: resend);

// Shopping
MotionQuantity(value: qty, max: 10, onChanged: setQty);
MotionPayment(pay: () => api.charge(cart), onDone: (ok) => ok ? showReceipt() : retry()); // a throw counts as declined
MotionOrderTimeline(current: 2, steps: const [MotionTimelineStep('Placed', 'Mon 9:41'), MotionTimelineStep('Packed'), MotionTimelineStep('On the way')]);
const MotionLottie(MotionAsset.coupon, autoplay: 'apply', size: 140);

// Security
MotionBiometric(authenticate: () => localAuth.authenticate(localizedReason: 'Unlock'), onResult: onUnlocked);
MotionPinPad(onCompleted: (pin) => api.checkPin(pin), onSuccess: unlock);

// System screens
MotionThemeSwitch(isDark: dark, onChanged: setDark);      // put MotionThemeReveal in MaterialApp.builder for the circular reveal
MotionPermission(kind: MotionPermissionKind.location, title: 'See what’s nearby', message: '...', onAllow: requestPermission, onLater: skip);
MotionStatusView.noResults();                            // also .notFound, .update, .maintenance, .offline, .empty

// Rewards
MotionStreak(count: days);
MotionReward.show(context, kind: MotionRewardKind.badge, title: 'Early bird', message: '5 workouts before 8am');
```

## Haptics and sound

Every widget fires a `MotionMoment` (tap, select, toggleOn, success, error, delete, unlock, reward and so on). Each moment has a haptic pattern: success is a light tap then a medium one, and error is heavy, medium, heavy. Turn haptics off with `MotionFeedback.hapticsEnabled = false`. Fire one yourself with `MotionFeedback.fire(context, MotionMoment.success)`.

Sounds are off unless you give `MotionTheme` an `onSound` callback. The package ships one short WAV per moment at `moment.assetKey`, and you choose the audio plugin. With `audioplayers`:

```dart
final players = <MotionMoment, AudioPlayer>{};

MaterialApp(
  themeAnimationDuration: Duration.zero,                // when using MotionThemeReveal
  builder: (context, child) => MotionTheme(
    onSound: soundOn
        ? (m) => players
            .putIfAbsent(m, () => AudioPlayer()..audioCache = AudioCache(prefix: '')..setPlayerMode(PlayerMode.lowLatency))
            .play(AssetSource(m.assetKey), volume: .6)
        : null,
    child: MotionThemeReveal(child: child!),
  ),
);
```

To use the shared-axis transition for every route on Android, keeping the iOS swipe-back gesture:

```dart
pageTransitionsTheme: const PageTransitionsTheme(builders: {
  TargetPlatform.android: MotionPageTransitionsBuilder(),
  TargetPlatform.iOS: CupertinoPageTransitionsBuilder(), // from package:cupertino_ui
}),
```

If `onRefresh` throws, `MotionRefresh` shows a red cross with a shake instead of the check.

## Colours

Every fill and stroke is named after a token: `Accent`, `Soft`, `Ink`, `Paper`, `Positive`, `Negative`, `Love`, `Spark`, `Muted`, `Shadow`. By default the colours come from `Theme.of(context)`, with `primary` as the accent and `onSurface` as the ink, so dark mode works automatically. To override them:

```dart
MotionTheme(
  palette: MotionPalette.fromTheme(Theme.of(context)).copyWith(accent: brandOrange),
  child: app,
);
```

## Segments

Each file has named markers, listed on `MotionAsset`. To drive one yourself:

```dart
final c = MotionController();
MotionLottie(MotionAsset.pullRefresh, controller: c);
c.seek('pull', 0.6);                      // follow a gesture
c.loop('refreshing');                     // spin
c.finishLoopThen('refreshing', 'done');   // finish the current loop, then draw the check
```

Every widget checks `MediaQuery.disableAnimations` and jumps straight to the final frame when reduced motion is on.

## Example and tests

`example/` is a full demo app: splash, onboarding, then four tabs. The Home tab opens **All components**, one page per area. Messages opens a working chat, and Profile has the theme switch, a streak and a sound toggle.

`example/test/` has 36 tests. `motion_kit_test.dart` loads every asset and checks its markers, renders a golden frame sheet of all 45 animations, verifies recolouring, and tests pull to refresh (success and failure, under both clamping and bouncing physics). It also covers the tab bar, the floating-button menu, the container transform, skeleton reveal, progress, toast, confetti, and the full splash → onboarding → tabs flow. `components_test.dart` covers the newer widgets: checkbox semantics, password reveal, code entry, search, swipe to delete with undo, context menu, sheet and dialog, load more, reactions and receipts, counter, rating, stepper, countdown, quantity limits, payment success and decline, PIN pad, fingerprint, status view, theme reveal, reward dialog, haptics with the sound hook. It also opens every gallery page.

```sh
cd example && flutter test
```
