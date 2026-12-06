import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lottie_motion_kit/lottie_motion_kit.dart';

Widget app(Widget child, {MotionPalette? palette}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3355FF)).copyWith(primary: const Color(0xFF3355FF))),
      home: palette == null ? child : MotionTheme(palette: palette, child: child),
    );

/// Lets asset loading (real async) complete.
Future<void> load(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
  }
}

Future<void> settle(WidgetTester tester, [Duration d = const Duration(seconds: 4)]) async {
  for (var t = Duration.zero; t < d; t += const Duration(milliseconds: 100)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
