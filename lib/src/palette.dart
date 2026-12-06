import 'package:material_ui/material_ui.dart';
import 'package:lottie/lottie.dart';

import 'haptics.dart';

/// Colours for the kit's tokens. Every fill and stroke in the animations is
/// named after one of these tokens, so a palette recolours all of them.
@immutable
class MotionPalette {
  const MotionPalette({
    this.accent = const Color(0xFF3355FF),
    this.soft = const Color(0xFFE4E9FF),
    this.ink = const Color(0xFF15171C),
    this.paper = const Color(0xFFFFFFFF),
    this.positive = const Color(0xFF12B76A),
    this.negative = const Color(0xFFF04438),
    this.love = const Color(0xFFFF3D68),
    this.spark = const Color(0xFFFFB020),
    this.muted = const Color(0xFFDCE0E8),
    this.shadow = const Color(0xFF0B1020),
  });

  /// Derives a palette from the app theme: primary drives `accent`, and
  /// outlines follow `onSurface` so icons work in light and dark mode.
  factory MotionPalette.fromTheme(ThemeData theme) {
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return MotionPalette(
      accent: scheme.primary,
      soft: Color.lerp(scheme.primary, scheme.surface, .86)!,
      ink: scheme.onSurface,
      negative: scheme.error,
      muted: dark ? const Color(0xFF3A3F4B) : const Color(0xFFDCE0E8),
      shadow: dark ? const Color(0xFF000000) : const Color(0xFF0B1020),
    );
  }

  final Color accent, soft, ink, paper, positive, negative, love, spark, muted, shadow;

  /// Token name to colour, matching the layer content names in the JSON.
  Map<String, Color> get tokens => {
        'Accent': accent,
        'Soft': soft,
        'Ink': ink,
        'Paper': paper,
        'Positive': positive,
        'Negative': negative,
        'Love': love,
        'Spark': spark,
        'Muted': muted,
        'Shadow': shadow,
      };

  /// Lottie delegates that apply this palette to fills and strokes.
  LottieDelegates get delegates => LottieDelegates(values: [
        for (final MapEntry(key: token, value: color) in tokens.entries) ...[
          ValueDelegate.color(['**', token], value: color),
          ValueDelegate.strokeColor(['**', token], value: color),
        ],
      ]);

  MotionPalette copyWith({
    Color? accent,
    Color? soft,
    Color? ink,
    Color? paper,
    Color? positive,
    Color? negative,
    Color? love,
    Color? spark,
    Color? muted,
    Color? shadow,
  }) =>
      MotionPalette(
        accent: accent ?? this.accent,
        soft: soft ?? this.soft,
        ink: ink ?? this.ink,
        paper: paper ?? this.paper,
        positive: positive ?? this.positive,
        negative: negative ?? this.negative,
        love: love ?? this.love,
        spark: spark ?? this.spark,
        muted: muted ?? this.muted,
        shadow: shadow ?? this.shadow,
      );

  /// The nearest [MotionTheme] palette, or one derived from [Theme].
  static MotionPalette of(BuildContext context) =>
      MotionTheme.maybeOf(context)?.palette ??
      MotionPalette.fromTheme(Theme.of(context));

  @override
  bool operator ==(Object other) =>
      other is MotionPalette &&
      other.tokens.entries.every((e) => e.value == tokens[e.key]);

  @override
  int get hashCode => Object.hashAll(tokens.values);
}

/// Overrides the palette, and plugs in sounds, for every Motion Kit widget below it.
class MotionTheme extends InheritedWidget {
  const MotionTheme({super.key, this.palette, this.onSound, required super.child});

  /// Null derives the palette from [Theme].
  final MotionPalette? palette;

  /// Called for every [MotionMoment] a widget fires. Null keeps the kit silent.
  final MotionSoundPlayer? onSound;

  static MotionTheme? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<MotionTheme>();

  @override
  bool updateShouldNotify(MotionTheme oldWidget) => palette != oldWidget.palette || onSound != oldWidget.onSound;
}
