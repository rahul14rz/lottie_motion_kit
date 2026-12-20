import 'package:flutter/widgets.dart';

import 'assets.dart';
import 'controller.dart';
import 'effects.dart';
import 'haptics.dart';
import 'labels.dart';
import 'motion_lottie.dart';

/// An animated on/off switch.
class MotionSwitch extends StatefulWidget {
  const MotionSwitch({super.key, required this.value, required this.onChanged, this.height = 32, this.semanticLabel});

  final bool value;

  /// Null disables the switch.
  final ValueChanged<bool>? onChanged;
  final double height;
  final String? semanticLabel;

  @override
  State<MotionSwitch> createState() => _MotionSwitchState();
}

class _MotionSwitchState extends State<MotionSwitch> {
  final _controller = MotionController();

  @override
  void didUpdateWidget(MotionSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      _controller.play(widget.value ? 'on' : 'off', instant: isMotionReduced(context));
    }
  }

  @override
  Widget build(BuildContext context) {
    final onChanged = widget.onChanged;
    return Semantics(
      toggled: widget.value,
      enabled: onChanged != null,
      label: widget.semanticLabel,
      onTap: onChanged == null ? null : () => onChanged(!widget.value),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null
            ? null
            : () {
                MotionFeedback.fire(context, widget.value ? MotionMoment.toggleOff : MotionMoment.toggleOn);
                onChanged(!widget.value);
              },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Center(
            widthFactor: 1,
            child: Opacity(
              opacity: onChanged == null ? .45 : 1,
              child: MotionLottie(
                MotionAsset.toggle,
                controller: _controller,
                size: widget.height,
                initialMarker: widget.value ? 'on' : 'off',
                initialAtEnd: true,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A two-state animation without gestures: plays [onMarker] when [value]
/// turns true and [offMarker] when it turns false, resting on the end of each.
class MotionStateIcon extends StatefulWidget {
  const MotionStateIcon({
    super.key,
    required this.asset,
    required this.value,
    this.onMarker = 'select',
    this.offMarker = 'deselect',
    this.size = 64,
  });

  final MotionAsset asset;
  final bool value;
  final String onMarker, offMarker;
  final double size;

  @override
  State<MotionStateIcon> createState() => _MotionStateIconState();
}

class _MotionStateIconState extends State<MotionStateIcon> {
  final _controller = MotionController();

  @override
  void didUpdateWidget(MotionStateIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      _controller.play(widget.value ? widget.onMarker : widget.offMarker, instant: isMotionReduced(context));
    }
  }

  @override
  Widget build(BuildContext context) => MotionLottie(
    widget.asset,
    controller: _controller,
    size: widget.size,
    initialMarker: widget.value ? widget.onMarker : widget.offMarker,
    initialAtEnd: true,
  );
}

/// A tappable two-state icon such as like or bookmark.
class MotionIconToggle extends StatelessWidget {
  const MotionIconToggle({
    super.key,
    required this.asset,
    required this.onMarker,
    required this.offMarker,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    this.size = 64,
  });

  const MotionIconToggle.like({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel = 'Like',
    this.size = 64,
  }) : asset = MotionAsset.like,
       onMarker = 'like',
       offMarker = 'unlike';

  const MotionIconToggle.bookmark({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel = 'Save',
    this.size = 64,
  }) : asset = MotionAsset.bookmark,
       onMarker = 'save',
       offMarker = 'unsave';

  final MotionAsset asset;
  final String onMarker, offMarker;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String semanticLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return Semantics(
      button: true,
      toggled: value,
      enabled: onChanged != null,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null
            ? null
            : () {
                MotionFeedback.fire(context, value ? MotionMoment.tap : MotionMoment.select);
                onChanged(!value);
              },
        child: MotionStateIcon(asset: asset, value: value, onMarker: onMarker, offMarker: offMarker, size: size),
      ),
    );
  }
}

/// An icon that plays [marker] on every tap, e.g. a bell or send button.
/// Pass a [controller] to play it from elsewhere (a new notification).
class MotionIconButton extends StatefulWidget {
  const MotionIconButton({
    super.key,
    required this.asset,
    required this.marker,
    required this.onPressed,
    required this.semanticLabel,
    this.controller,
    this.size = 64,
    this.resetMarker,
    this.resetAfter = const Duration(milliseconds: 1600),
  });

  /// Copy to clipboard: morphs into a check, then back after [resetAfter].
  const MotionIconButton.copy({
    super.key,
    required this.onPressed,
    this.semanticLabel = 'Copy',
    this.controller,
    this.size = 64,
    this.resetAfter = const Duration(milliseconds: 1600),
  }) : asset = MotionAsset.copied,
       marker = 'copy',
       resetMarker = 'reset';

  const MotionIconButton.addToCart({
    super.key,
    required this.onPressed,
    this.semanticLabel = 'Add to cart',
    this.controller,
    this.size = 64,
  }) : asset = MotionAsset.addToCart,
       marker = 'add',
       resetMarker = null,
       resetAfter = Duration.zero;

  const MotionIconButton.bell({
    super.key,
    required this.onPressed,
    this.semanticLabel = 'Notifications',
    this.controller,
    this.size = 64,
  }) : asset = MotionAsset.bell,
       marker = 'ring',
       resetMarker = null,
       resetAfter = Duration.zero;

  const MotionIconButton.send({
    super.key,
    required this.onPressed,
    this.semanticLabel = 'Send',
    this.controller,
    this.size = 64,
  }) : asset = MotionAsset.send,
       marker = 'send',
       resetMarker = null,
       resetAfter = Duration.zero;

  final MotionAsset asset;
  final String marker;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final MotionController? controller;
  final double size;

  /// Marker played [resetAfter] the tap, to return to the resting state.
  final String? resetMarker;
  final Duration resetAfter;

  @override
  State<MotionIconButton> createState() => _MotionIconButtonState();
}

class _MotionIconButtonState extends State<MotionIconButton> {
  late MotionController _controller = widget.controller ?? MotionController();
  int _presses = 0;

  Future<void> _press() async {
    final press = ++_presses;
    final instant = isMotionReduced(context);
    await _controller.play(widget.marker, instant: instant);
    final reset = widget.resetMarker;
    if (reset == null) return;
    await Future<void>.delayed(widget.resetAfter);
    if (mounted && press == _presses) await _controller.play(reset, instant: instant);
  }

  @override
  void didUpdateWidget(MotionIconButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      _controller = widget.controller ?? MotionController();
    }
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = widget.onPressed;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed == null
            ? null
            : () {
                MotionFeedback.fire(context, MotionMoment.select);
                _press();
                onPressed();
              },
        child: MotionLottie(widget.asset, controller: _controller, size: widget.size),
      ),
    );
  }
}

/// Launch screen mark. Plays the intro, waits for [ready], plays the outro,
/// then calls [onFinished] so you can swap in the first route. If [ready]
/// fails, the error goes to [FlutterError.onError] and the splash still
/// finishes, so check your own start-up state in [onFinished].
class MotionSplash extends StatefulWidget {
  const MotionSplash({
    super.key,
    required this.ready,
    required this.onFinished,
    this.size = 240,
    this.asset = MotionAsset.splash,
  });

  /// Any asset with `intro` and `outro` markers, such as [MotionAsset.splash].
  final MotionAsset asset;
  final Future<void> ready;
  final VoidCallback onFinished;
  final double size;

  @override
  State<MotionSplash> createState() => _MotionSplashState();
}

class _MotionSplashState extends State<MotionSplash> {
  final _controller = MotionController();
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final instant = isMotionReduced(context);
    final ready = widget.ready.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {
        FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack, library: 'lottie_motion_kit'));
      },
    );
    () async {
      await _controller.play('intro', instant: instant);
      await ready;
      await _controller.play('outro', instant: instant);
      if (mounted) widget.onFinished();
    }();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: MotionLabels.of(context).loading,
    child: MotionLottie(widget.asset, controller: _controller, size: widget.size),
  );
}
