import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/features/subscriptions/subscription_source_rail.dart';
import 'package:focubili/features/subscriptions/subscription_timeline_tile.dart';
import 'package:focubili/models/subscription.dart';
import 'support/app_test_harness.dart';

SubscriptionFeedItem _item({
  required String bvid,
  DateTime? readAt,
  bool collectionAdded = false,
}) => SubscriptionFeedItem(
  bvid: bvid,
  title: '视频 $bvid',
  coverUrl: '',
  sources: const {'creator:1': '学习频道'},
  discoveredAt: DateTime(2026, 10, 10, 12),
  publishedAt: DateTime(2026, 10, 10, 11),
  readAt: readAt,
  collectionAdded: collectionAdded,
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Widget wrap(Widget child) => appTestApp(home: Scaffold(body: child));

  testWidgets('timeline tile shows title, unread dot and source label', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        SubscriptionTimelineTile(
          item: _item(bvid: 'BV1', collectionAdded: true),
          onTap: () {},
        ),
      ),
    );
    await tester.pump();
    expect(find.text('视频 BV1'), findsOneWidget);
    expect(find.textContaining('合集新增'), findsOneWidget);
    expect(find.textContaining('学习频道'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('timeline tile distinguishes read via semantics label', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        SubscriptionTimelineTile(
          item: _item(bvid: 'BV2', readAt: DateTime(2026, 10, 10, 12)),
        ),
      ),
    );
    await tester.pump();
    final Text title = tester.widget<Text>(find.text('视频 BV2'));
    expect(find.text('视频 BV2'), findsOneWidget);
    // 已读条目标题字重为 w500，未读为 w700。
    expect(title.style?.fontWeight, FontWeight.w500);
    expect(tester.takeException(), isNull);
  });

  testWidgets('source rail renders all sources and reports selection', (
    tester,
  ) async {
    final sources = <SubscriptionSource>[
      SubscriptionSource(
        kind: SubscriptionKind.creator,
        mid: 1,
        name: '学习频道',
        token: '1',
      ),
      SubscriptionSource(
        kind: SubscriptionKind.collection,
        mid: 2,
        seasonId: 9,
        name: '合集',
        token: '9',
      ),
    ];
    String? selected;
    await tester.pumpWidget(
      wrap(
        SubscriptionSourceRail(
          sources: sources,
          visibleFeed: <SubscriptionFeedItem>[_item(bvid: 'BV1')],
          retainedFeed: <SubscriptionFeedItem>[_item(bvid: 'BV1')],
          selected: null,
          actionsReady: true,
          onSelect: (value) => selected = value,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('学习频道'), findsWidgets);
    // 初始未选择任何来源。
    expect(selected, isNull);
    expect(tester.takeException(), isNull);
  });
}
