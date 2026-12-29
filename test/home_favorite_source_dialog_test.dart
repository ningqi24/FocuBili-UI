import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/features/focus/home_favorite_source_dialog.dart';
import 'support/app_test_harness.dart';

/// 验证首页收藏来源弹窗的两个平级入口与取消语义。
void main() {
  Widget host(void Function(bool?) onResult) => appTestApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            key: const Key('open'),
            onPressed: () async {
              final result = await showDialog<bool>(
                context: context,
                builder: (_) => const HomeFavoriteSourceDialog(),
              );
              onResult(result);
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );

  testWidgets('本机收藏夹返回 true', (tester) async {
    bool? result = true;
    await tester.pumpWidget(host((value) => result = value));
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    expect(find.text('本机收藏夹'), findsOneWidget);
    expect(find.text('B 站收藏夹'), findsOneWidget);
    await tester.tap(find.byKey(const Key('home-favorite-source-local')));
    await tester.pumpAndSettle();
    expect(result, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('B 站收藏夹返回 false', (tester) async {
    bool? result = true;
    await tester.pumpWidget(host((value) => result = value));
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-favorite-source-bilibili')));
    await tester.pumpAndSettle();
    expect(result, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('关闭按钮返回 null 且不隐式选择', (tester) async {
    bool? result = true;
    await tester.pumpWidget(host((value) => result = value));
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-favorite-source-close')));
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(tester.takeException(), isNull);
  });
}
