import 'package:material_ui/material_ui.dart';

import 'assets.dart';
import 'controller.dart';
import 'effects.dart';
import 'haptics.dart';
import 'labels.dart';
import 'motion_lottie.dart';
import 'palette.dart';

enum _BioState { idle, scanning, success, fail }

/// Fingerprint prompt. Tap (or [autoStart]) to scan while [authenticate]
/// runs, e.g. `local_auth`'s `authenticate`; then it turns green, or red with
/// a shake and asks to try again.
class MotionBiometric extends StatefulWidget {
  const MotionBiometric({
    super.key,
    required this.authenticate,
    this.onResult,
    this.autoStart = false,
    this.size = 120,
    this.idleLabel = 'Touch to unlock',
    this.scanningLabel = 'Scanning…',
    this.successLabel = 'Verified',
    this.failLabel = 'Not recognised. Tap to try again',
  });

  final Future<bool> Function() authenticate;
  final ValueChanged<bool>? onResult;
  final bool autoStart;
  final double size;
  final String idleLabel, scanningLabel, successLabel, failLabel;

  @override
  State<MotionBiometric> createState() => _MotionBiometricState();
}

class _MotionBiometricState extends State<MotionBiometric> {
  final _controller = MotionController();
  _BioState _state = _BioState.idle;

  @override
  void initState() {
    super.initState();
    if (widget.autoStart) WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    if (!mounted || _state == _BioState.scanning || _state == _BioState.success) return;
    final instant = isMotionReduced(context);
    setState(() => _state = _BioState.scanning);
    if (!instant) _controller.loop('scan');
    bool ok;
    try {
      ok = await widget.authenticate();
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    setState(() => _state = ok ? _BioState.success : _BioState.fail);
    MotionFeedback.fire(context, ok ? MotionMoment.unlock : MotionMoment.error);
    final next = ok ? 'success' : 'fail';
    instant ? await _controller.play(next, instant: true) : await _controller.finishLoopThen('scan', next);
    if (mounted) widget.onResult?.call(ok);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = switch (_state) {
      _BioState.idle => widget.idleLabel,
      _BioState.scanning => widget.scanningLabel,
      _BioState.success => widget.successLabel,
      _BioState.fail => widget.failLabel,
    };
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _start,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MotionLottie(
              MotionAsset.fingerprint,
              controller: _controller,
              size: widget.size,
              initialMarker: 'fail',
              initialAtEnd: true,
            ),
            const SizedBox(height: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              child: ExcludeSemantics(
                key: ValueKey(label),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: _state == _BioState.fail ? scheme.error : scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _PinState { entering, checking, wrong, right }

/// A PIN pad. Dots pop as you type; on a wrong PIN they turn red, shake and
/// clear; on the right one they turn green.
class MotionPinPad extends StatefulWidget {
  const MotionPinPad({super.key, required this.onCompleted, this.length = 4, this.onSuccess});

  /// Checks the PIN; return true to accept it.
  final Future<bool> Function(String pin) onCompleted;
  final int length;
  final VoidCallback? onSuccess;

  @override
  State<MotionPinPad> createState() => _MotionPinPadState();
}

class _MotionPinPadState extends State<MotionPinPad> {
  String _pin = '';
  _PinState _state = _PinState.entering;
  int _wrong = 0;

  Future<void> _key(String k) async {
    if (_state != _PinState.entering) return;
    if (k == '<') {
      if (_pin.isNotEmpty) setState(() => _pin = _pin.substring(0, _pin.length - 1));
      return;
    }
    if (_pin.length >= widget.length) return;
    setState(() => _pin += k);
    if (_pin.length < widget.length) return;
    setState(() => _state = _PinState.checking);
    var ok = false;
    try {
      ok = await widget.onCompleted(_pin);
    } catch (error, stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack, library: 'lottie_motion_kit'));
    }
    if (!mounted) return;
    if (ok) {
      MotionFeedback.fire(context, MotionMoment.unlock);
      setState(() => _state = _PinState.right);
      widget.onSuccess?.call();
      return;
    }
    setState(() {
      _state = _PinState.wrong;
      _wrong++;
    });
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (mounted) {
      setState(() {
        _pin = '';
        _state = _PinState.entering;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = MotionPalette.of(context);
    final dotColor = switch (_state) {
      _PinState.wrong => scheme.error,
      _PinState.right => palette.positive,
      _ => scheme.primary,
    };
    // Keypads and digit entry keep the same order in right-to-left languages.
    return Column(
      mainAxisSize: MainAxisSize.min,
      textDirection: TextDirection.ltr,
      children: [
        Semantics(
          liveRegion: true,
          label: _state == _PinState.wrong
              ? MotionLabels.of(context).wrongPin
              : MotionLabels.of(context).pinProgress(_pin.length, widget.length),
          child: MotionShake(
            trigger: _wrong == 0 ? null : _wrong,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              textDirection: TextDirection.ltr,
              children: [
                for (var i = 0; i < widget.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 9),
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey('${i < _pin.length}'),
                      tween: Tween(begin: i < _pin.length ? .4 : 1, end: 1),
                      duration: const Duration(milliseconds: 420),
                      curve: MotionSpringCurve.bouncy,
                      builder: (context, s, child) => Transform.scale(scale: s, child: child),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < _pin.length ? dotColor : Colors.transparent,
                          border: Border.all(color: i < _pin.length ? dotColor : scheme.outline, width: 2),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 28),
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
          ['', '0', '<'],
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              textDirection: TextDirection.ltr,
              children: [
                for (final k in row)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: k.isEmpty
                        ? const SizedBox.square(dimension: 72)
                        : Semantics(
                            button: true,
                            label: k == '<' ? MotionLabels.of(context).delete : k,
                            child: MotionPressable(
                              scale: .88,
                              onTap: () => _key(k),
                              child: Container(
                                width: 72,
                                height: 72,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: k == '<' ? Colors.transparent : scheme.surfaceContainerHigh,
                                ),
                                child: k == '<'
                                    ? const Icon(Icons.backspace_outlined)
                                    : Text(
                                        k,
                                        style: Theme.of(context).textTheme.headlineSmall
                                            ?.copyWith(fontWeight: FontWeight.w600),
                                      ),
                              ),
                            ),
                          ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
