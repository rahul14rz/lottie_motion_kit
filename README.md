# Lottie Motion Kit

[![pub.dev version](https://img.shields.io/pub/v/lottie_motion_kit)](https://pub.dev/packages/lottie_motion_kit)
[![Checks and release](https://github.com/rahul14rz/lottie_motion_kit/actions/workflows/checks-and-release.yml/badge.svg?branch=main&event=push)](https://github.com/rahul14rz/lottie_motion_kit/actions/workflows/checks-and-release.yml)
[![MIT license](https://img.shields.io/badge/license-MIT-yellow)](https://github.com/rahul14rz/lottie_motion_kit/blob/main/LICENSE)

Add animated feedback to everyday Flutter interactions, from saving a bookmark to pulling to refresh. The kit includes 45 recolourable Lottie animations, ready-to-use widgets, and 14 optional feedback sounds.

![Animated preview of the bookmark, pull-to-refresh and success animations](https://raw.githubusercontent.com/rahul14rz/lottie_motion_kit/main/media/motion-preview-animated.webp)

[API reference](https://pub.dev/documentation/lottie_motion_kit/latest/)

## Install

Requires Flutter 3.47 or later and Dart 3.13 or later within the Dart 3 series.

```sh
flutter pub add lottie_motion_kit
```

## Quick start

This example uses `MaterialApp` and `Scaffold` from `material_ui`. Add it as a direct dependency if your app doesn't already use it.

```sh
flutter pub add material_ui
```

Paste this into `lib/main.dart`, then run the app and tap the bookmark to save or remove it.

```dart
import 'package:material_ui/material_ui.dart';
import 'package:lottie_motion_kit/lottie_motion_kit.dart';

void main() => runApp(const MaterialApp(home: BookmarkDemo()));

class BookmarkDemo extends StatefulWidget {
  const BookmarkDemo({super.key});

  @override
  State<BookmarkDemo> createState() => _BookmarkDemoState();
}

class _BookmarkDemoState extends State<BookmarkDemo> {
  bool _saved = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: MotionIconToggle.bookmark(
          value: _saved,
          onChanged: (saved) => setState(() => _saved = saved),
          semanticLabel: _saved ? 'Remove bookmark' : 'Save bookmark',
        ),
      ),
    );
  }
}
```

## Choose a widget

| Interaction | Start with |
| --- | --- |
| Loading, empty states, and one-shot feedback | `MotionLottie`, `MotionProgress`, `MotionReveal`, `MotionStatusView` |
| Like, bookmark, send, and copy | `MotionIconToggle`, `MotionIconButton`, `MotionSwitch` |
| Pull to refresh, swipe to delete, and load more | `MotionRefresh`, `MotionSwipeToDelete`, `MotionLoadMore` |
| Toasts, sheets, dialogs, and menus | `MotionToast`, `showMotionSheet`, `showMotionDialog`, `MotionContextMenu` |
| Onboarding and navigation | `MotionOnboarding`, `MotionTabBar`, `MotionPageRoute`, `MotionContainer` |
| Forms, chat, and media | `MotionPasswordField`, `MotionOtpField`, `MotionMessageBubble`, `MotionPlayPauseButton` |
| Checkout, rewards, and security | `MotionOrderTimeline`, `MotionReward`, `MotionBiometric`, `MotionPinPad` |

See the [API reference](https://pub.dev/documentation/lottie_motion_kit/latest/) for constructors, callbacks, and the full list of components.

### Loading and success

Use `loop` for an ongoing state and `autoplay` for a one-shot result. Marker names are listed on each `MotionAsset`. For gesture-driven playback, give the widget a `MotionController` and call `seek` after `onLoaded` or `controller.ready`.

```dart
const loadingIndicator = MotionLottie(
  MotionAsset.spinner,
  loop: 'loop',
  size: 48,
);

const successIndicator = MotionLottie(
  MotionAsset.success,
  autoplay: 'play',
  size: 80,
);
```

Give meaningful status animations a text or semantics label in the surrounding UI. When reduced motion is enabled, `MotionLottie` holds loops on a still frame and shows the final frame for one-shot playback.

### Preload animations for the next screen

Warm the Lottie composition cache for a few animations while the current screen is visible. Widgets that use those assets can reuse the parsed compositions while they remain cached.

```dart
await MotionAsset.preloadAll([MotionAsset.bookmark, MotionAsset.success]);
```

For a single animation, use `await MotionAsset.bookmark.preload()`. If the destination uses a custom `DefaultAssetBundle`, pass that same bundle to `preload` or `preloadAll`.

### Pull to refresh

Wrap a vertical scrollable and return the actual refresh future. A successful refresh draws a check. If the future throws, the indicator shows an error.

```dart
Widget refreshableFeed({
  required Future<void> Function() reload,
  required List<Widget> items,
}) {
  return MotionRefresh(
    onRefresh: reload,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: items,
    ),
  );
}
```

## Colour, haptics, and sound

`MotionLottie` derives its palette from the nearest `material_ui` theme, using `colorScheme.primary` for accents and `colorScheme.onSurface` for outlines. Override `palette` on one animation or wrap a subtree in `MotionTheme`.

```dart
Widget withMotionAccent(BuildContext context, Color accent, Widget child) {
  return MotionTheme(
    palette: MotionPalette.fromTheme(Theme.of(context)).copyWith(accent: accent),
    child: child,
  );
}
```

Widgets with tactile feedback use `MotionFeedback`. Set `MotionFeedback.hapticsEnabled = false` to disable those haptics. Sound playback is opt-in through `MotionTheme.onSound`. The callback receives a `MotionMoment` whose `assetKey` points to the bundled WAV. Use your app's audio player to play it.

Flutter bundles the package's declared Lottie and sound assets when your app depends on it, including assets you never play.

## Translate the built-in labels

Screen reader labels and tooltips that widgets don't take as parameters are in English by default. Set your own once with `MotionLabelsScope`, above the navigator so menus and other routes see it.

```dart
MaterialApp(
  builder: (context, child) => MotionLabelsScope(
    labels: const MotionLabels(loading: 'Chargement', close: 'Fermer'),
    child: child!,
  ),
  home: const HomePage(),
)
```

Visible text and labels with their own parameter, such as `semanticLabel` or `nextLabel`, are still set on the widget.

## Package skill for coding agents

The package bundles `lottie-motion-kit-usage`, a skill with Flutter examples and guidance on widget choice, preloading, playback markers, theme overrides, and reduced motion. After adding or updating the dependency, run this from your app directory and select the skill.

```sh
dart run skills@ get -p lottie_motion_kit
```

The Dart CLI installs the skill into your project's agent skills directory. See the [Dart package skills guide](https://dart.dev/ai/package-skills) for installation options and updates.

## Example app

Run the [example app](https://pub.dev/packages/lottie_motion_kit/example) to try the components in context.

```sh
cd example
flutter pub get
flutter run
```

Run `flutter test` from the same directory to check asset markers, widget interactions, and golden frames.

## License

[MIT](https://github.com/rahul14rz/lottie_motion_kit/blob/main/LICENSE)
