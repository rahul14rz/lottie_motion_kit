import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'palette.dart';

/// Plays a [MotionMoment]'s sound. Wire it to your audio package, e.g.
/// `(m) => player.play(AssetSource(m.assetKey))` with an `AudioCache(prefix: '')`.
typedef MotionSoundPlayer = void Function(MotionMoment moment);

typedef _Pulse = (int ms, Future<void> Function() haptic);

/// A moment the user should feel. Each has a haptic pattern and a matching
/// sound in `packages/lottie_motion_kit/sounds/`.
enum MotionMoment {
  tap('tap', [(0, HapticFeedback.selectionClick)]),
  select('select', [(0, HapticFeedback.lightImpact)]),
  toggleOn('toggle_on', [(0, HapticFeedback.lightImpact)]),
  toggleOff('toggle_off', [(0, HapticFeedback.selectionClick)]),
  tick('tick', [(0, HapticFeedback.selectionClick)]),
  pop('pop', [(0, HapticFeedback.mediumImpact)]),
  success('success', [(0, HapticFeedback.lightImpact), (110, HapticFeedback.mediumImpact)]),
  warning('warning', [(0, HapticFeedback.mediumImpact), (120, HapticFeedback.mediumImpact)]),
  error('error', [
    (0, HapticFeedback.heavyImpact),
    (90, HapticFeedback.mediumImpact),
    (180, HapticFeedback.heavyImpact),
  ]),
  delete('delete', [(0, HapticFeedback.mediumImpact)]),
  unlock('unlock', [(0, HapticFeedback.lightImpact), (80, HapticFeedback.heavyImpact)]),
  reward('reward', [
    (0, HapticFeedback.mediumImpact),
    (120, HapticFeedback.lightImpact),
    (220, HapticFeedback.heavyImpact),
  ]),
  recordStart('record_start', [(0, HapticFeedback.heavyImpact)]),
  recordStop('record_stop', [(0, HapticFeedback.mediumImpact)]);

  const MotionMoment(this.file, this._pattern);

  final String file;
  final List<_Pulse> _pattern;

  /// Asset key of the bundled sound.
  String get assetKey => 'packages/lottie_motion_kit/sounds/$file.wav';
}

/// Fires a moment's haptic pattern and, if a [MotionTheme] provides
/// `onSound`, its sound. Every Motion Kit widget goes through here.
abstract final class MotionFeedback {
  /// Turn all haptics off, e.g. from a user setting.
  static bool hapticsEnabled = true;

  static void fire(BuildContext context, MotionMoment moment) {
    context.getInheritedWidgetOfExactType<MotionTheme>()?.onSound?.call(moment);
    if (hapticsEnabled) unawaited(_play(moment._pattern));
  }

  static Future<void> _play(List<_Pulse> pattern) async {
    var at = 0;
    for (final (ms, haptic) in pattern) {
      if (ms > at) {
        await Future<void>.delayed(Duration(milliseconds: ms - at));
        at = ms;
      }
      await haptic();
    }
  }
}
