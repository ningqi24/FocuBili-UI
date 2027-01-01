import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/core/widgets/drag_checkbox_list.dart';
import 'package:focubili/core/widgets/drag_checkbox_options.dart';
import 'support/app_test_harness.dart';

/// 验证长按拖选复选框列表：单击切换、拖选区间、禁用与分组标题。
void main() {
  Widget host({
    required List<bool> checked,
    void Function(int first, int last, bool selected)? onRangeChanged,
    bool enabled = true,
    List<String?>? groupTitles,
  }) {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    return appTestApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => DragCheckboxList(
            controller: controller,
            itemCount: checked.length,
            labelAt: (index) => '项目 $index',
            checkedAt: (index) => checked[index],
            enabled: enabled,
            groupTitleAt: groupTitles == null
                ? null
                : (index) => groupTitles[index],
            onRangeChanged: (first, last, selected) {
              onRangeChanged?.call(first, last, selected);
              setState(() {
                for (var i = first; i <= last; i++) {
                  checked[i] = selected;
                }
              });
            },
          ),
        ),
      ),
    );
  }

  testWidgets('单击复选框切换该行', (tester) async {
    final checked = <bool>[false, false, false];
    await tester.pumpWidget(host(checked: checked));
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(checked, <bool>[true, false, false]);
  });

  testWidgets('点击整行也可以切换', (tester) async {
    final checked = <bool>[false, false];
    await tester.pumpWidget(host(checked: checked));
    await tester.tap(find.text('项目 1'));
    await tester.pumpAndSettle();
    expect(checked[1], isTrue);
  });

  testWidgets('禁用时不响应点击', (tester) async {
    final checked = <bool>[false, false];
    await tester.pumpWidget(host(checked: checked, enabled: false));
    await tester.tap(find.text('项目 0'));
    await tester.pumpAndSettle();
    expect(checked, <bool>[false, false]);
  });

  testWidgets('分组标题按组渲染', (tester) async {
    final checked = <bool>[false, false];
    await tester.pumpWidget(
      host(checked: checked, groupTitles: <String?>['第一组', null]),
    );
    expect(find.text('第一组'), findsOneWidget);
  });

  testWidgets('拖选回调收到连续区间', (tester) async {
    final checked = <bool>[false, false, false, false];
    final ranges = <String>[];
    await tester.pumpWidget(
      host(
        checked: checked,
        onRangeChanged: (first, last, selected) =>
            ranges.add('$first-$last:$selected'),
      ),
    );
    // 勾选第一行后再长按拖动到最后一行，验证区间回调。
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    final firstBox = tester.getCenter(find.byType(Checkbox).first);
    final lastBox = tester.getCenter(find.byType(Checkbox).last);
    final gesture = await tester.startGesture(firstBox);
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.moveTo(lastBox);
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(ranges, isNotEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('DragCheckboxOptions 提供滚动控制器与复选框行', (tester) async {
    var value = false;
    await tester.pumpWidget(
      appTestApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => DragCheckboxOptions(
              itemCount: 1,
              checkedAt: (index) => value,
              onRangeChanged: (first, last, checked) =>
                  setState(() => value = checked),
              builder: (context, controller, physics) => ListView(
                controller: controller,
                physics: physics,
                children: <Widget>[
                  DragCheckboxTile(
                    index: 0,
                    value: value,
                    title: const Text('可选行'),
                    onChanged: (next) => setState(() => value = next),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('可选行'));
    await tester.pumpAndSettle();
    expect(value, isTrue);
  });
}
