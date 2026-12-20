import 'package:flutter/widgets.dart';
import 'package:lottie/lottie.dart';

import 'effects.dart';
import 'assets.dart';
import 'controller.dart';
import 'palette.dart';

/// Renders one kit animation, recoloured with the ambient [MotionPalette].
///
/// Pass [autoplay] to play a marker once on load, or [loop] to repeat one.
/// Use a [MotionController] to drive segments yourself.
class MotionLottie extends StatefulWidget {
  const MotionLottie(
    this.asset, {
    super.key,
    this.controller,
    this.autoplay,
    this.loop,
    this.size,
    this.palette,
    this.initialMarker,
    this.initialAtEnd = false,
    this.onLoaded,
    this.fit = BoxFit.contain,
  });

  /// How the artboard fills the box. Use [BoxFit.cover] for full-screen effects.
  final BoxFit fit;

  final MotionAsset asset;
  final MotionController? controller;

  /// Marker to play once when loaded.
  final String? autoplay;

  /// Marker to repeat while visible.
  final String? loop;

  /// Height in logical pixels; width follows the artboard's aspect ratio.
  final double? size;

  /// Overrides the ambient palette.
  final MotionPalette? palette;

  /// Marker to rest on before anything plays (start, or end if [initialAtEnd]).
  final String? initialMarker;
  final bool initialAtEnd;
  final VoidCallback? onLoaded;

  @override
  State<MotionLottie> createState() => _MotionLottieState();
}

class _MotionLottieState extends State<MotionLottie> with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(vsync: this);
  late MotionController _controller = widget.controller ?? MotionController();
  LottieComposition? _composition;

  @override
  void didUpdateWidget(MotionLottie oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      _controller.detach();
      _controller = widget.controller ?? MotionController();
      if (_composition case final composition?) _controller.attach(_animation, composition);
    }
    // A new asset applies its markers in [_loaded]; the old file may not have them.
    if (widget.asset != oldWidget.asset) _composition = null;
    if (_composition == null) return;
    if (widget.loop != oldWidget.loop) {
      if (widget.loop == null) _animation.stop();
      _start();
    } else if (widget.autoplay != oldWidget.autoplay && widget.loop == null) {
      _start();
    }
  }

  /// Plays [MotionLottie.loop], or failing that [MotionLottie.autoplay].
  void _start() {
    final reduce = isMotionReduced(context);
    if (widget.loop case final name?) {
      reduce ? _controller.seek(name, .5) : _controller.loop(name);
    } else if (widget.autoplay case final name?) {
      _controller.play(name, instant: reduce);
    }
  }

  @override
  void dispose() {
    _controller.detach();
    _animation.dispose();
    super.dispose();
  }

  void _loaded(LottieComposition composition) {
    _composition = composition;
    _animation.duration = composition.duration;
    _controller.attach(_animation, composition);
    final rest = widget.initialMarker;
    if (rest != null) _controller.seek(rest, widget.initialAtEnd ? 1 : 0);
    _start();
    widget.onLoaded?.call();
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.size;
    return Lottie.asset(
      widget.asset.assetName,
      package: MotionAsset.package,
      bundle: DefaultAssetBundle.of(context),
      controller: _animation,
      onLoaded: _loaded,
      delegates: (widget.palette ?? MotionPalette.of(context)).delegates,
      height: height,
      width: height == null ? null : height * widget.asset.aspectRatio,
      fit: widget.fit,
      frameRate: FrameRate.max,
    );
  }
}
