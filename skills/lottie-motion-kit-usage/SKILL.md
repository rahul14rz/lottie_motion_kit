---
name: lottie-motion-kit-usage
description: Use when adding or debugging lottie_motion_kit widgets in a Flutter app, including feedback animations, bookmark and like toggles, pull-to-refresh, and named Lottie playback segments.
---

# Use Lottie Motion Kit

Check the resolved `lottie_motion_kit` version in the app's `pubspec.lock`. Use the [package documentation](https://pub.dev/packages/lottie_motion_kit) for that version, or its Dart declarations in the resolved dependency, to verify signatures and marker names. Import the public library with `package:lottie_motion_kit/lottie_motion_kit.dart`.

## Pick the widget for the interaction

| Need | Use |
| --- | --- |
| Loading or one-shot feedback | `MotionLottie` with `loop` or `autoplay` and a marker from the selected asset |
| Like or bookmark | `MotionIconToggle.like` or `MotionIconToggle.bookmark` with the app's boolean state and an `onChanged` handler |
| Pull-to-refresh | `MotionRefresh` around an existing vertical scrollable |
| Known progress | `MotionProgress` with progress between `0.0` and `1.0` |
| Transient message | `MotionToast.show` from a context inside the app's overlay |

Keep business state in the app. For toggles, update the displayed value in `onChanged` and keep it in sync with the underlying model. For pull-to-refresh, use a vertical scrollable that accepts drag gestures even when content is short. Return the actual refresh future. If the operation fails, let the future complete with an error so the indicator can show failure.

```dart
import 'package:flutter/widgets.dart';
import 'package:lottie_motion_kit/lottie_motion_kit.dart';

Widget bookmarkButton({
  required bool saved,
  required ValueChanged<bool> onChanged,
}) {
  return MotionIconToggle.bookmark(
    value: saved,
    onChanged: onChanged,
    semanticLabel: saved ? 'Remove bookmark' : 'Bookmark',
  );
}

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

## Preload animations for the next screen

With version 1.1.0 or later, use `await MotionAsset.bookmark.preload()` for one asset or `await MotionAsset.preloadAll([MotionAsset.bookmark, MotionAsset.success])` for a group. Preload a small set before navigating while the current screen is visible. If the destination uses a custom `DefaultAssetBundle`, pass the same bundle to the preload call so playback can reuse the cached composition.

## Drive named segments

Markers belong to individual assets. For example, `spinner` uses `loop`, `success` uses `play`, `bookmark` uses `save` and `unsave`, and `pullRefresh` uses `pull`, `release`, `refreshing`, `done`, and `failed`. Check the installed `MotionAsset` declarations or the corresponding Lottie JSON before passing a marker string.

Use one `MotionController` per rendered animation and keep it in the owning widget's state. Use `initialMarker` and `initialAtEnd` for a resting pose. Call `seek` after `controller.ready` or the widget's `onLoaded` callback when mapping a gesture to a fraction of a named segment. When calling `play` directly, pass `instant: true` when the app's reduced-motion preference calls for an immediate transition. For automatic playback use the widget's built-in `autoplay` or `loop` behavior.

## Apply theme and feedback

- Use `MotionLottie.palette` for one animation or wrap a subtree in `MotionTheme(palette: ..., child: ...)` to recolor it.
- Pass a `ThemeData` from `package:material_ui/material_ui.dart` to `MotionPalette.fromTheme`. If the app imports that library, list `material_ui` as a direct dependency.
- Provide a real text or semantics label for meaningful loading and result states. Keep decorative motion out of the semantics tree when a nearby label already conveys its meaning.
- To translate built-in screen reader labels and tooltips, wrap the navigator in `MotionLabelsScope(labels: MotionLabels(...))` from `MaterialApp.builder`. This needs version 1.2.0 or later.
- For sound, set `MotionTheme.onSound` only when the app opts in. Let the app's audio player play the resolved `MotionMoment.assetKey` and manage the player's lifecycle. Verify the asset-bundling instructions for the installed version before changing the app's asset declarations.
- When verifying an integration, exercise the final state, failure or reversal where applicable, and reduced motion.
