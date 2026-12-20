## 1.2.0

- Adds `MotionLabels` and `MotionLabelsScope` to translate the built-in screen reader labels and tooltips.
- `MotionIconButton` and `MotionPlayPauseButton` tell screen readers whether they are enabled.
- `MotionPhoto` no longer throws when its full-screen viewer closes in debug builds.
- Right-to-left languages: `MotionCounter`, `MotionCountdown`, `MotionPinPad` and `MotionOtpField` no longer show digits or keys in reverse order.
- Right-to-left languages: fixes the layout or touch handling of `MotionRating`, `MotionTabBar`, `MotionStepper`, `MotionSwipeToDelete`, `MotionSearchBar`, `MotionFabMenu` and `MotionCollapsingHeader`.
- Changing `loop` or `autoplay` on a `MotionLottie` now takes effect.
- `MotionCountdown` restarts when its `duration` changes.
- `MotionRefresh` recovers when `onRefresh` throws before returning a future.

## 1.1.2

- `MotionCountdown` no longer runs 20 times faster when the system disables animations.
- `MotionTabBar` tabs can be activated with a screen reader.
- `MotionRating` selects the star you tap, including its left half.
- `MotionPinPad` accepts another attempt after `onCompleted` throws.
- `MotionSplash` still finishes when `ready` fails.
- `MotionLoadMore` shows a retry button when `onLoad` throws. Adds `retryLabel`.
- Reduced motion now also follows iOS Reduce Motion.
- The like and bookmark `MotionIconToggle`s report their enabled state to screen readers.

## 1.1.1

- Adds pub.dev version, GitHub Actions status, and MIT license badges to the README.

## 1.1.0

- Adds `MotionAsset.preload()` and `MotionAsset.preloadAll()` to load selected Lottie compositions before a widget needs them.
- Documents preloading in the README and bundled coding agent skill.

## 1.0.2

- Bundles the `lottie-motion-kit-usage` skill for AI coding agents.
- Reworks the README with a runnable bookmark example, a widget guide, and skill installation instructions.

## 1.0.1

- Adds a source code link, an animation preview, and search topics to the pub.dev listing.
- Adds a runnable quick-start example to the README.

## 1.0.0

- Adds 45 Lottie animations, 14 feedback sounds, and reusable Flutter widgets.
- Includes an example app with interactive demos.
