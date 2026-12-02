import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/models/account_collection.dart';
import 'package:focubili/models/following_group.dart';
import 'package:focubili/services/following_group_service.dart';

/// 验证关注分组数据层：按账号隔离、保存/恢复、合并去重、删除记忆与自动同步镜像。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  FollowedCreator creator(int mid, String name) => FollowedCreator(
    mid: mid,
    name: name,
    avatarUrl: '',
    sign: '',
    officialDescription: '',
    followedAt: null,
  );

  FollowingGroupService service() => FollowingGroupService(
    preferencesLoader: () async => SharedPreferences.getInstance(),
  );

  test('按账号 UID 隔离，访客拒绝访问', () async {
    final s = service();
    await s.save(1, [FollowingGroup(id: 'a', name: 'A')]);
    expect((await s.load(1)).map((g) => g.name), ['A']);
    expect(await s.load(2), isEmpty);
    expect(() => FollowingGroupService.storageKey(0), throwsStateError);
  });

  test('保存并读回分组与自动同步开关', () async {
    final s = service();
    await s.save(7, [
      FollowingGroup(
        id: 'g1',
        name: '数学',
        remoteId: 100,
        members: [creator(1, 'UP1')],
      ),
    ]);
    await s.saveAutoSync(7, true);
    final state = await s.loadState(7);
    expect(state.groups.single.name, '数学');
    expect(state.groups.single.members.single.name, 'UP1');
    expect(state.autoSync, isTrue);
  });

  test('合并不重复成员，删除的远端分组不复活', () async {
    final s = service();
    await s.save(9, [
      FollowingGroup(
        id: 'g1',
        name: '保留',
        remoteId: 100,
        members: [creator(1, 'UP1')],
      ),
      FollowingGroup(id: 'g2', name: '删除', remoteId: 200),
    ]);
    // 删除远端 200 分组
    await s.save(9, [
      FollowingGroup(
        id: 'g1',
        name: '保留',
        remoteId: 100,
        members: [creator(1, 'UP1')],
      ),
    ]);
    expect(await s.deletedRemoteIds(9), contains(200));

    final result = await s.merge(
      FollowingGroupImport(9, [
        FollowingGroup(
          id: 'x1',
          name: '保留',
          remoteId: 100,
          members: [creator(1, 'UP1'), creator(2, 'UP2')],
        ),
        FollowingGroup(
          id: 'x2',
          name: '删除',
          remoteId: 200,
          members: [creator(3, 'UP3')],
        ),
      ]),
    );
    // 已存在的成员不重复添加；被删分组跳过
    final group = result.firstWhere((g) => g.remoteId == 100);
    expect(group.members.map((m) => m.mid).toSet(), {1, 2});
    expect(result.where((g) => g.remoteId == 200), isEmpty);
  });

  test('mirrorFromBilibili 用远端快照替换，保留本机自建分组', () async {
    final s = service();
    await s.save(5, [FollowingGroup(id: 'local', name: '本机自建')]);
    await s.mirrorFromBilibili(
      FollowingGroupImport(5, [
        FollowingGroup(
          id: 'r1',
          name: '远端A',
          remoteId: 300,
          members: [creator(9, 'UP9')],
        ),
      ]),
    );
    final groups = await s.load(5);
    expect(groups.map((g) => g.name).toSet(), {'本机自建', '远端A'});
    expect(groups.where((g) => g.remoteId == 300), hasLength(1));
  });
}
