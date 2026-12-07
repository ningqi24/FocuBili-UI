import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/models/dashboard_layout.dart';
import 'package:focubili/services/dashboard_layout_service.dart';

/// 构造一张登记卡片；sectionTitle 表示首次登记时的默认分组。
DashboardCardDefinition _card(
  String id, {
  String? sectionTitle,
  bool required = false,
}) => DashboardCardDefinition(
  id: id,
  title: id,
  icon: Icons.circle,
  required: required,
  sectionTitle: sectionTitle,
  builder: (_) => const SizedBox.shrink(),
);

/// 验证分组作为独立实体的行为：归属、重命名、启用、整组移动与迁移。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final cards = <DashboardCardDefinition>[
    _card('a', sectionTitle: '学习资产'),
    _card('b', sectionTitle: '学习资产'),
    _card('c', sectionTitle: '内容与系统'),
    _card('d'),
  ];

  test('登记表补齐分组与卡片归属', () {
    final layout = DashboardLayout(order: const <String>[]).reconcile(cards);
    expect(layout.sections.map((s) => s.id), <String>['学习资产', '内容与系统']);
    expect(layout.cardSection['a'], '学习资产');
    expect(layout.cardSection['b'], '学习资产');
    expect(layout.cardSection['c'], '内容与系统');
    // 没有登记分组的卡片不归属任何分组。
    expect(layout.cardSection.containsKey('d'), isFalse);
  });

  test('移动卡片不改变分组归属', () {
    final base = DashboardLayout(order: const <String>[]).reconcile(cards);
    // 把 a 移到 c 之后：顺序变了，但 a 仍属于“学习资产”。
    final moved = base.move('a', 'c', after: true);
    expect(moved.order.indexOf('a'), greaterThan(moved.order.indexOf('c')));
    expect(moved.cardSection['a'], '学习资产');
    expect(moved.sectionOfCard('a')?.title, '学习资产');
  });

  test('重命名分组只改标题，不移动卡片', () {
    final base = DashboardLayout(order: const <String>[]).reconcile(cards);
    final renamed = base.renameSection('学习资产', '我的学习');
    expect(renamed.sectionOf('学习资产')?.title, '我的学习');
    // 归属仍指向原分组编号。
    expect(renamed.cardSection['a'], '学习资产');
    expect(renamed.order, base.order);
  });

  test('空标题被忽略', () {
    final base = DashboardLayout(order: const <String>[]).reconcile(cards);
    final renamed = base.renameSection('学习资产', '   ');
    expect(renamed.sectionOf('学习资产')?.title, '学习资产');
  });

  test('停用分组后卡片保留但标题不渲染', () {
    final base = DashboardLayout(order: const <String>[]).reconcile(cards);
    final disabled = base.setSectionEnabled('学习资产', false);
    expect(disabled.sectionOf('学习资产')?.enabled, isFalse);
    // 卡片仍在可见列表里。
    final visible = disabled.visibleCards(cards).map((c) => c.id);
    expect(visible, containsAll(<String>['a', 'b']));
  });

  test('隐藏分组后其卡片不再出现', () {
    final base = DashboardLayout(order: const <String>[]).reconcile(cards);
    final hidden = base.setSectionHidden('学习资产', true);
    final visible = hidden.visibleCardsInOrder(cards).map((c) => c.id);
    expect(visible, isNot(contains('a')));
    expect(visible, isNot(contains('b')));
    expect(visible, contains('c'));
  });

  test('重新归属卡片（跨组移动确认后）', () {
    final base = DashboardLayout(order: const <String>[]).reconcile(cards);
    final reassigned = base.reassign('a', '内容与系统');
    expect(reassigned.cardSection['a'], '内容与系统');
  });

  test('v1 数据可升级且不丢顺序与隐藏', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'dashboard.layout.test':
          '{"version":1,"order":["a","b","c","d"],"hidden":["d"]}',
    });
    final prefs = await SharedPreferences.getInstance();
    final service = DashboardLayoutService(
      preferencesLoader: () async => prefs,
    );
    final layout = await service.load('test', cards);
    expect(layout.order, <String>['a', 'b', 'c', 'd']);
    expect(layout.hidden, contains('d'));
    // 分组按登记表补齐。
    expect(layout.sectionOf('学习资产'), isNotNull);
  });

  test('保存后再读取保留分组与归属', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final service = DashboardLayoutService(
      preferencesLoader: () async => prefs,
    );
    final base = DashboardLayout(order: const <String>[]).reconcile(cards);
    final edited = base
        .renameSection('学习资产', '我的学习')
        .setSectionEnabled('内容与系统', false);
    await service.save('test', edited);
    final reloaded = await service.load('test', cards);
    expect(reloaded.sectionOf('学习资产')?.title, '我的学习');
    expect(reloaded.sectionOf('内容与系统')?.enabled, isFalse);
    expect(reloaded.cardSection['a'], '学习资产');
  });

  test('停用与收起都可以恢复', () {
    final base = DashboardLayout(order: const <String>[]).reconcile(cards);
    // 停用后能重新启用。
    final disabled = base.setSectionEnabled('学习资产', false);
    expect(disabled.sectionOf('学习资产')?.enabled, isFalse);
    final reEnabled = disabled.setSectionEnabled('学习资产', true);
    expect(reEnabled.sectionOf('学习资产')?.enabled, isTrue);
    // 收起后能重新展开，卡片回到可见列表。
    final folded = base.setSectionHidden('学习资产', true);
    expect(
      folded.visibleCardsInOrder(cards).map((c) => c.id),
      isNot(contains('a')),
    );
    final unfolded = folded.setSectionHidden('学习资产', false);
    expect(unfolded.visibleCardsInOrder(cards).map((c) => c.id), contains('a'));
  });

  test('整组移动同时重排卡片顺序', () {
    final base = DashboardLayout(order: const <String>[]).reconcile(cards);
    // 初始：a,b(学习资产) 然后 c(内容与系统) 然后 d
    final ids = base.order;
    expect(ids.indexOf('a'), lessThan(ids.indexOf('c')));
    final moved = base.moveSection('内容与系统', '学习资产');
    // 分组顺序反转
    expect(moved.sections.map((s) => s.id).toList(), <String>['内容与系统', '学习资产']);
    // 卡片顺序也跟着变：c 现在排在 a 之前
    expect(moved.order.indexOf('c'), lessThan(moved.order.indexOf('a')));
    // 同组卡片仍然连续
    expect(moved.order.indexOf('b'), moved.order.indexOf('a') + 1);
    // 未归属分组的 d 仍在最后
    expect(moved.order.last, 'd');
  });
}
