import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';

/// The animations in the kit, with the marker names each one exposes.
enum MotionAsset {
  /// Launch mark. Markers: `intro`, `outro`.
  splash('splash', 1),
  /// Confirmation state. Marker: `play`.
  success('success', 1),
  /// Failure state with a shake. Marker: `play`.
  error('error', 1),
  /// Floating document over an open tray. Marker: `loop`.
  emptyState('empty_state', 1),
  /// Indeterminate arc. Marker: `loop`.
  spinner('spinner', 1),
  /// Three bouncing dots. Marker: `loop`.
  dots('dots', 2),
  /// Pull indicator. Markers: `pull`, `release`, `refreshing`, `done`, `failed`.
  pullRefresh('pull_refresh', 1),
  /// Heart burst. Markers: `like`, `unlike`.
  like('like', 1),
  /// Ribbon fill. Markers: `save`, `unsave`.
  bookmark('bookmark', 1),
  /// Switch. Markers: `on`, `off`.
  toggle('toggle', 144 / 88),
  /// Ringing bell with badge. Marker: `ring`.
  bell('bell', 1),
  /// Paper plane take-off. Marker: `send`.
  send('send', 1),

  /// Tab icons. Markers: `select`, `deselect`.
  tabHome('tab_home', 1),
  tabSearch('tab_search', 1),
  tabChat('tab_chat', 1),
  tabProfile('tab_profile', 1),

  /// Wi-Fi searching for a connection. Marker: `loop`.
  offline('offline', 1),
  /// Determinate ring with a download arrow. Markers: `progress`, `complete`.
  progress('progress', 1),
  /// Copy to clipboard. Markers: `copy`, `reset`.
  copied('copied', 1),
  /// Item drops into a bag, badge pops. Marker: `add`.
  addToCart('add_to_cart', 1),

  /// Onboarding scenes. Markers: `enter` (scrub with the page), `idle` (loop).
  onboardDiscover('onboard_discover', 1),
  onboardConnect('onboard_connect', 1),
  onboardSecure('onboard_secure', 1),

  /// Full-screen confetti. Marker: `burst`.
  confetti('confetti', 360 / 640),

  /// Checkbox. Markers: `check`, `uncheck`.
  checkbox('checkbox', 1),
  /// Password visibility. Markers: `hide`, `show`.
  passwordEye('password_eye', 1),
  /// Typing dots for chat. Marker: `loop`.
  typing('typing', 2),
  /// Message ticks. Markers: `sent`, `delivered`, `read`.
  receipt('receipt', 1.5),
  /// Play/pause morph. Markers: `pause` (play → pause), `play` (pause → play).
  playPause('play_pause', 1),
  /// Voice recording. Markers: `start`, `loop`, `stop`.
  record('record', 1),
  /// One rating star. Markers: `rate`, `unrate`.
  star('star', 1),
  /// Card payment. Markers: `processing` (loop), `success`, `declined`.
  payment('payment', 1),
  /// Coupon applied. Marker: `apply`.
  coupon('coupon', 1.5),
  /// Fingerprint. Markers: `scan` (loop), `success`, `fail`.
  fingerprint('fingerprint', 1),
  /// Padlock. Markers: `unlock`, `lock`.
  lock('lock', 1),
  /// Sun and moon. Markers: `dark`, `light`.
  themeToggle('theme_toggle', 1),
  /// Location permission. Markers: `drop`, `loop`.
  location('location', 1),
  /// Camera permission. Markers: `enter`, `idle` (loop).
  camera('camera', 1),
  /// Status screens. Marker: `loop`.
  noResults('no_results', 1),
  notFound('not_found', 1),
  update('update', 1),
  maintenance('maintenance', 1),
  /// Streak flame. Markers: `ignite`, `loop`.
  streak('streak', 1),
  /// Badge unlocked. Marker: `unlock`.
  badge('badge', 1),
  /// Level up. Marker: `play`.
  levelUp('level_up', 1);

  const MotionAsset(this.file, this.aspectRatio);

  /// File name without extension, under `lottie/`.
  final String file;

  /// Width / height of the artboard.
  final double aspectRatio;

  /// Asset key inside this package.
  String get assetName => 'lottie/$file.json';

  /// Package that bundles the asset.
  static const package = 'lottie_motion_kit';

  /// Loads this animation into the shared Lottie composition cache.
  ///
  /// Call after Flutter's bindings are initialized. Pass [bundle] when the
  /// destination widget uses a custom asset bundle. Defaults to [rootBundle].
  /// The future completes after loading, or completes with the load error.
  Future<void> preload({AssetBundle? bundle}) async {
    await AssetLottie(
      assetName,
      package: package,
      bundle: bundle ?? rootBundle,
    ).load();
  }

  /// Loads the selected [assets] into the shared Lottie composition cache.
  ///
  /// Uses the same [bundle] for each asset. See [preload] for bundle selection
  /// and error handling.
  static Future<void> preloadAll(
    Iterable<MotionAsset> assets, {
    AssetBundle? bundle,
  }) async {
    await Future.wait(assets.map((asset) => asset.preload(bundle: bundle)));
  }
}
