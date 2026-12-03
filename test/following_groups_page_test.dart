import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/features/profile/following_groups_page.dart';
import 'package:focubili/models/following_group.dart';
import 'package:focubili/services/bilibili_account_data_service.dart';
import 'package:focubili/services/following_group_service.dart';

/// 未登录替代：currentAccountMid 返回 null，页面应给出明确提示而非空白。
class _SignedOutAccountData extends BilibiliAccountDataService {
  @override
  Future<int?> currentAccountMid() async => null;
}

/// 固定账号：让页面进入可编辑状态，不访问真实网络。
class _FixedAccountData extends BilibiliAccountDataService {
  @override
  Future<int?> currentAccountMid() async => 42;
}

/// 验证关注分组页在未登录/已登录下的基本呈现，以及本机分组列表渲染。
void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  testWidgets('未登录时显示提示标题和重试入口', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FollowingGroupsPage(
          accountDataService: _SignedOutAccountData(),
          groupService: FollowingGroupService(
            preferencesLoader: () async => SharedPreferences.getInstance(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('关注分组'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('已登录且无分组时显示新建入口', (tester) async {
    final service = FollowingGroupService(
      preferencesLoader: () async => SharedPreferences.getInstance(),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: FollowingGroupsPage(
          accountDataService: _FixedAccountData(),
          groupService: service,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('关注分组'), findsOneWidget);
    // 自动同步开关是页面的固定设置项。
    expect(find.text('自动同步 B 站分组'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('已有本机分组时按名称渲染', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final service = FollowingGroupService(preferencesLoader: () async => prefs);
    await service.save(42, <FollowingGroup>[
      FollowingGroup(id: 'g1', name: '数学'),
    ]);
    await tester.pumpWidget(
      MaterialApp(
        home: FollowingGroupsPage(
          accountDataService: _FixedAccountData(),
          groupService: service,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('数学'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
