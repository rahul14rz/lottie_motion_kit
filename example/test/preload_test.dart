import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie_motion_kit/lottie_motion_kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

class _CountingBundle extends CachingAssetBundle {
  static final _composition = utf8.encode(
    '{"v":"5.7.0","fr":30,"ip":0,"op":30,"w":48,"h":48,"layers":[]}',
  );

  final loads = <String, int>{};
  bool failNextLoad = false;

  @override
  Future<ByteData> load(String key) async {
    loads.update(key, (count) => count + 1, ifAbsent: () => 1);
    if (failNextLoad) {
      failNextLoad = false;
      throw StateError('Load failed');
    }
    return ByteData.sublistView(_composition);
  }
}

void main() {
  const bookmark = MotionAsset.bookmark;
  const success = MotionAsset.success;
  final bookmarkKey = 'packages/${MotionAsset.package}/${bookmark.assetName}';
  final successKey = 'packages/${MotionAsset.package}/${success.assetName}';

  testWidgets('playback reuses compositions from a grouped preload', (
    tester,
  ) async {
    final bundle = _CountingBundle();
    await MotionAsset.preloadAll([bookmark, success, bookmark], bundle: bundle);
    await bookmark.preload(bundle: bundle);

    final bookmarkController = MotionController();
    final successController = MotionController();
    await tester.pumpWidget(
      app(
        DefaultAssetBundle(
          bundle: bundle,
          child: Row(
            children: [
              MotionLottie(bookmark, controller: bookmarkController, size: 48),
              MotionLottie(success, controller: successController, size: 48),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(bookmarkController.isReady, isTrue);
    expect(successController.isReady, isTrue);
    expect(bundle.loads, {bookmarkKey: 1, successKey: 1});
  });

  testWidgets(
    'preloading respects bundle identity and can retry a failed load',
    (tester) async {
      final firstBundle = _CountingBundle();
      final secondBundle = _CountingBundle()..failNextLoad = true;

      await bookmark.preload(bundle: firstBundle);
      await expectLater(
        bookmark.preload(bundle: secondBundle),
        throwsStateError,
      );
      await bookmark.preload(bundle: secondBundle);

      expect(firstBundle.loads, {bookmarkKey: 1});
      expect(secondBundle.loads, {bookmarkKey: 2});
    },
  );
}
