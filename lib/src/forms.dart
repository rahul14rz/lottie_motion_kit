import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'assets.dart';
import 'effects.dart';
import 'haptics.dart';
import 'labels.dart';
import 'widgets.dart';

/// A checkbox whose box fills on a spring and draws its check.
class MotionCheckbox extends StatelessWidget {
  const MotionCheckbox({super.key, required this.value, required this.onChanged, this.label, this.size = 24});

  final bool value;

  /// Null disables the checkbox.
  final ValueChanged<bool>? onChanged;
  final Widget? label;

  /// Size of the box itself.
  final double size;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    final canvas = size * 72 / 38;
    return MergeSemantics(
      child: Semantics(
        checked: value,
        enabled: onChanged != null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onChanged == null
              ? null
              : () {
                  MotionFeedback.fire(context, value ? MotionMoment.toggleOff : MotionMoment.toggleOn);
                  onChanged(!value);
                },
          child: Opacity(
            opacity: onChanged == null ? .45 : 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: math.max(canvas, 48),
                    height: math.max(canvas, 48),
                    child: Center(
                      child: MotionStateIcon(
                        asset: MotionAsset.checkbox,
                        value: value,
                        onMarker: 'check',
                        offMarker: 'uncheck',
                        size: canvas,
                      ),
                    ),
                  ),
                  if (label case final label?) Flexible(child: label),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A password field with an animated show/hide eye. It shakes when
/// `decoration.errorText` changes.
class MotionPasswordField extends StatefulWidget {
  const MotionPasswordField({
    super.key,
    this.controller,
    this.decoration = const InputDecoration(labelText: 'Password'),
    this.onChanged,
    this.onSubmitted,
    this.textInputAction,
    this.autofillHints = const [AutofillHints.password],
  });

  final TextEditingController? controller;
  final InputDecoration decoration;
  final ValueChanged<String>? onChanged, onSubmitted;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;

  @override
  State<MotionPasswordField> createState() => _MotionPasswordFieldState();
}

class _MotionPasswordFieldState extends State<MotionPasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => MotionShake(
    trigger: widget.decoration.errorText,
    child: TextField(
      controller: widget.controller,
      obscureText: _hidden,
      enableSuggestions: false,
      autocorrect: false,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      decoration: widget.decoration.copyWith(
        suffixIcon: Semantics(
          button: true,
          label: _hidden ? MotionLabels.of(context).showPassword : MotionLabels.of(context).hidePassword,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              MotionFeedback.fire(context, MotionMoment.tap);
              setState(() => _hidden = !_hidden);
            },
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: MotionStateIcon(
                  asset: MotionAsset.passwordEye,
                  value: _hidden,
                  onMarker: 'hide',
                  offMarker: 'show',
                  size: 40,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// One-time code entry: a row of boxes that pop each digit in. Set [error]
/// to shake the boxes and tint them red; clear the [controller] to retry.
class MotionOtpField extends StatefulWidget {
  const MotionOtpField({
    super.key,
    this.length = 6,
    this.controller,
    this.onChanged,
    this.onCompleted,
    this.error = false,
    this.autofocus = false,
  });

  final int length;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged, onCompleted;
  final bool error, autofocus;

  @override
  State<MotionOtpField> createState() => _MotionOtpFieldState();
}

class _MotionOtpFieldState extends State<MotionOtpField> {
  late final TextEditingController _ctrl = widget.controller ?? TextEditingController();
  final _focus = FocusNode();
  int _errors = 0;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_changed);
    _ctrl.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void didUpdateWidget(MotionOtpField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.error && !oldWidget.error) _errors++;
  }

  @override
  void dispose() {
    _ctrl.removeListener(_changed);
    if (widget.controller == null) _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = _ctrl.text;
    return MotionShake(
      trigger: _errors == 0 ? null : _errors,
      haptic: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _focus.requestFocus,
        child: LayoutBuilder(
          builder: (context, box) {
            final width = math.min(52.0, (box.maxWidth - 8.0 * widget.length) / widget.length);
            return Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  width: 1,
                  height: 1,
                  child: Opacity(
                    opacity: 0,
                    child: TextField(
                      controller: _ctrl,
                      focusNode: _focus,
                      autofocus: widget.autofocus,
                      keyboardType: TextInputType.number,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(widget.length),
                      ],
                      showCursor: false,
                      enableInteractiveSelection: false,
                      decoration: const InputDecoration.collapsed(hintText: ''),
                      onChanged: (v) {
                        MotionFeedback.fire(context, MotionMoment.tick);
                        widget.onChanged?.call(v);
                        if (v.length == widget.length) widget.onCompleted?.call(v);
                      },
                    ),
                  ),
                ),
                ExcludeSemantics(
                  // Codes read left to right in every language.
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    textDirection: TextDirection.ltr,
                    children: [
                      for (var i = 0; i < widget.length; i++)
                        _OtpBox(
                          width: width,
                          char: i < text.length ? text[i] : null,
                          active: _focus.hasFocus && i == math.min(text.length, widget.length - 1),
                          error: widget.error,
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _OtpBox extends StatelessWidget {
  const _OtpBox({required this.width, required this.char, required this.active, required this.error});

  final double width;
  final String? char;
  final bool active, error;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final border = error
        ? scheme.error
        : active
        ? scheme.primary
        : scheme.outlineVariant;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      width: width,
      height: width * 1.18,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: error ? scheme.errorContainer.withValues(alpha: .35) : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border, width: active || error ? 2 : 1.4),
      ),
      alignment: Alignment.center,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 420),
        // Spring only the scale: an overshooting value can't drive opacity.
        transitionBuilder: (child, a) => FadeTransition(
          opacity: CurvedAnimation(parent: a, curve: const Interval(0, .4)),
          child: ScaleTransition(
            scale: CurvedAnimation(parent: a, curve: MotionSpringCurve.bouncy),
            child: child,
          ),
        ),
        child: char != null
            ? Text(
                char!,
                key: ValueKey(char),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              )
            : active
            ? const _Caret(key: ValueKey('caret'))
            : const SizedBox.shrink(),
      ),
    );
  }
}

class _Caret extends StatefulWidget {
  const _Caret({super.key});

  @override
  State<_Caret> createState() => _CaretState();
}

class _CaretState extends State<_Caret> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 520))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _c,
    child: Container(width: 2, height: 22, color: Theme.of(context).colorScheme.primary),
  );
}

/// A search button that springs open into a full-width field.
class MotionSearchBar extends StatefulWidget {
  const MotionSearchBar({
    super.key,
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.hintText = 'Search',
    this.onOpenChanged,
  });

  final TextEditingController? controller;
  final ValueChanged<String>? onChanged, onSubmitted;
  final String hintText;
  final ValueChanged<bool>? onOpenChanged;

  @override
  State<MotionSearchBar> createState() => _MotionSearchBarState();
}

class _MotionSearchBarState extends State<MotionSearchBar> {
  late final TextEditingController _ctrl = widget.controller ?? TextEditingController();
  final _focus = FocusNode();
  bool _open = false;

  void _set(bool open) {
    if (open == _open) return;
    MotionFeedback.fire(context, MotionMoment.tap);
    setState(() => _open = open);
    if (open) {
      _focus.requestFocus();
    } else {
      _focus.unfocus();
      if (_ctrl.text.isNotEmpty) {
        _ctrl.clear();
        widget.onChanged?.call('');
      }
    }
    widget.onOpenChanged?.call(open);
  }

  @override
  void dispose() {
    if (widget.controller == null) _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const h = 52.0;
    return LayoutBuilder(
      builder: (context, box) {
        final full = box.maxWidth;
        return Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: _open ? 1 : 0),
            duration: Duration(milliseconds: _open ? 600 : 260),
            curve: _open ? MotionSpringCurve.snappy : Curves.easeInCubic,
            builder: (context, t, row) => Container(
              width: (h + (full - h) * t).clamp(h, full),
              height: h,
              decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(h / 2)),
              clipBehavior: Clip.antiAlias,
              child: OverflowBox(
                minWidth: full,
                maxWidth: full,
                alignment: AlignmentDirectional.centerStart,
                child: Row(
                  children: [
                    IconButton(
                      tooltip: _open ? null : widget.hintText,
                      onPressed: () => _set(true),
                      icon: Transform.rotate(angle: t * -.35, child: const Icon(Icons.search)),
                    ),
                    Expanded(
                      child: IgnorePointer(
                        ignoring: !_open,
                        child: Opacity(
                          opacity: ((t - .25) / .75).clamp(0.0, 1.0),
                          child: TextField(
                            controller: _ctrl,
                            focusNode: _focus,
                            onChanged: widget.onChanged,
                            onSubmitted: widget.onSubmitted,
                            textInputAction: TextInputAction.search,
                            decoration: InputDecoration.collapsed(hintText: widget.hintText),
                          ),
                        ),
                      ),
                    ),
                    Opacity(
                      opacity: ((t - .5) / .5).clamp(0.0, 1.0),
                      child: Transform.rotate(
                        angle: (1 - t) * math.pi / 2,
                        child: IconButton(
                          tooltip: MotionLabels.of(context).closeSearch,
                          onPressed: _open ? () => _set(false) : null,
                          icon: const Icon(Icons.close),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
