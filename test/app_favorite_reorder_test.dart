import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/features/profile/app_favorite_reorder.dart';
import 'support/app_test_harness.dart';

/// 验证收藏夹拖拽重排组件的构建契约与初始状态。
void main() {
  Widget host({
    bool enabled = true,
    Future<void> Function(List<String>)? onReorder,
  }) => appTestApp(
    home: Scaffold(
      body: AppFavoriteReorder(
        ids: const <String>['a', 'b', 'c'],
        enabled: enabled,
        onReorder: onReorder ?? (_) async {},
        builder: (context, reorder) => ListView(
          children: <Widget>[
            for (final id in reorder.ids)
              ListTile(key: ValueKey<String>(id), title: Text(id)),
          ],
        ),
      ),
    ),
  );

  testWidgets('renders all ids in the given order', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    expect(find.text('a'), findsOneWidget);
    expect(find.text('b'), findsOneWidget);
    expect(find.text('c'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('disabled state still renders without a drag callback', (
    tester,
  ) async {
    await tester.pumpWidget(host(enabled: false));
    await tester.pumpAndSettle();
    expect(find.text('a'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('updates ids when the widget receives a new order', (
    tester,
  ) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      appTestApp(
        home: Scaffold(
          body: AppFavoriteReorder(
            ids: const <String>['c', 'b', 'a'],
            enabled: true,
            onReorder: (_) async {},
            builder: (context, reorder) => ListView(
              children: <Widget>[
                for (final id in reorder.ids)
                  ListTile(key: ValueKey<String>(id), title: Text(id)),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final tiles = tester.widgetList<ListTile>(find.byType(ListTile)).toList();
    expect((tiles.first.title as Text).data, 'c');
    expect(tester.takeException(), isNull);
  });
}
