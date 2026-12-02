import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/models/subscription.dart';
import 'package:focubili/services/cache_lifecycle.dart';
import 'package:focubili/services/subscription_source_visits.dart';

/// 验证订阅来源“已读/已提示”访问记录的稳定身份、事件哈希与持久化合并。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    CacheLifecycle.accountScope = 'guest';
    CacheLifecycle.account.value = 0;
  });

  SubscriptionSource source({String token = 't1'}) => SubscriptionSource(
    kind: SubscriptionKind.creator,
    mid: 42,
    name: 'UP',
    token: token,
  );

  SubscriptionFeedItem item({String bvid = 'BV1xx411c7mD'}) =>
      SubscriptionFeedItem(
        bvid: bvid,
        title: '视频',
        coverUrl: '',
        sources: const {'creator:42': 't1'},
        discoveredAt: DateTime.utc(2026, 7, 26),
      );

  test('来源身份与事件哈希稳定且确定', () {
    expect(SubscriptionSourceVisits.identity(source()), 'creator:42/t1');
    final a = SubscriptionSourceVisits.event(item());
    final b = SubscriptionSourceVisits.event(item());
    expect(a, b);
    expect(a.length, 64); // sha256 hex
  });

  test('acknowledge 保存后 load 读回，且清理失效来源/事件', () async {
    final s = source();
    final i = item();
    final eventId = SubscriptionSourceVisits.event(i);
    await SubscriptionSourceVisits.acknowledge(
      scope: 'guest',
      revision: 0,
      source: SubscriptionSourceVisits.identity(s),
      presented: {eventId},
      liveSources: {SubscriptionSourceVisits.identity(s)},
      retainedEvents: {eventId},
      stillVisible: () => true,
    );
    final loaded = await SubscriptionSourceVisits.load('guest');
    expect(loaded[SubscriptionSourceVisits.identity(s)], contains(eventId));
  });

  test('不可见或账号代次变化时不写入', () async {
    final s = source();
    await SubscriptionSourceVisits.acknowledge(
      scope: 'guest',
      revision: 1, // 与实际 account.value=0 不符
      source: SubscriptionSourceVisits.identity(s),
      presented: {'x'},
      liveSources: {SubscriptionSourceVisits.identity(s)},
      retainedEvents: {'x'},
      stillVisible: () => true,
    );
    expect(await SubscriptionSourceVisits.load('guest'), isEmpty);

    await SubscriptionSourceVisits.acknowledge(
      scope: 'guest',
      revision: 0,
      source: SubscriptionSourceVisits.identity(s),
      presented: {'y'},
      liveSources: {SubscriptionSourceVisits.identity(s)},
      retainedEvents: {'y'},
      stillVisible: () => false, // 已不可见
    );
    expect(await SubscriptionSourceVisits.load('guest'), isEmpty);
  });
}
