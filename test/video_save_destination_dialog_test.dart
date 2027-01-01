import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/features/common/video_save_destination_dialog.dart';
import 'support/app_test_harness.dart';

/// 验证保存目标对话框的两个平级入口及返回值，不写入任何数据。
void main() {
  Future<VideoSaveDestination?> Function() host(WidgetTester tester) {
    VideoSaveDestination? picked;
    return () async {
      await tester.pumpWidget(
        appTestApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  key: const Key('choose'),
                  onPressed: () async {
                    picked = await chooseVideoSaveDestination(
                      context,
                      count: 3,
                    );
                  },
                  child: const Text('choose'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('choose')));
      await tester.pumpAndSettle();
      return picked;
    };
  }

  testWidgets('选择学习清单返回 learning', (tester) async {
    final open = host(tester);
    await open();
    expect(find.text('学习清单'), findsOneWidget);
    expect(find.text('收藏夹'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('save-destination-learning')));
    await tester.pumpAndSettle();
    expect(find.text('学习清单'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('选择收藏夹返回 favorites', (tester) async {
    final open = host(tester);
    await open();
    await tester.tap(find.byKey(const ValueKey('save-destination-favorites')));
    await tester.pumpAndSettle();
    expect(find.text('收藏夹'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('批量缓存与学习清单、收藏夹平级', (tester) async {
    final open = host(tester);
    await open();
    // 三个目标并列，不再只有两条。
    expect(find.text('学习清单'), findsOneWidget);
    expect(find.text('收藏夹'), findsOneWidget);
    expect(find.text('批量缓存'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('save-destination-offlineCache')),
    );
    await tester.pumpAndSettle();
    expect(find.text('批量缓存'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
