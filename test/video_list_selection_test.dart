import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/core/widgets/drag_selection_region.dart';
import 'package:focubili/features/common/video_list_selection.dart';
import 'package:focubili/models/public_profile.dart';

/// 验证多选状态的稳定 BV 选择、区间拖动与可见性裁剪。
void main() {
  CreatorVideo video(String bvid) => CreatorVideo(
    bvid: bvid,
    title: bvid,
    coverUrl: '',
    duration: const Duration(minutes: 1),
  );

  final items = <CreatorVideo>[
    video('BV1'),
    video('BV2'),
    video('BV3'),
    video('BV4'),
  ];

  DragSelectionUpdate update({
    required int anchor,
    required int previous,
    required int current,
    required bool checked,
  }) =>
      (anchor: anchor, previous: previous, current: current, checked: checked);

  test('toggle 添加/移除并激活选择', () {
    final selection = VideoListSelection();
    expect(selection.active, isFalse);
    selection.toggle('BV1');
    expect(selection.active, isTrue);
    expect(selection.ids, {'BV1'});
    selection.toggle('BV1');
    expect(selection.ids, isEmpty);
  });

  test('start 可选地加入起点，end 清空', () {
    final selection = VideoListSelection();
    selection.start('BV2');
    expect(selection.ids, {'BV2'});
    selection.end();
    expect(selection.active, isFalse);
    expect(selection.ids, isEmpty);
  });

  test('区间拖动按原子区间选中，往回拖可缩短范围', () {
    final selection = VideoListSelection();
    selection.start('BV1');
    // 第一帧建立拖动前快照
    selection.range(
      update(anchor: 0, previous: 0, current: 0, checked: true),
      items,
    );
    expect(selection.ids, {'BV1'});
    // 拖到索引 2
    selection.range(
      update(anchor: 0, previous: 0, current: 2, checked: true),
      items,
    );
    expect(selection.ids, {'BV1', 'BV2', 'BV3'});
    // 往回拖到索引 1，只保留 1..2 的区间
    selection.range(
      update(anchor: 0, previous: 2, current: 1, checked: true),
      items,
    );
    expect(selection.ids, {'BV1', 'BV2'});
  });

  test('取消勾选区间会移出这些 BV', () {
    final selection = VideoListSelection();
    selection.start();
    selection.ids = {'BV1', 'BV2', 'BV3'};
    selection.range(
      update(anchor: 1, previous: 1, current: 1, checked: true),
      items,
    );
    selection.range(
      update(anchor: 1, previous: 1, current: 2, checked: false),
      items,
    );
    expect(selection.ids, {'BV1'});
  });

  test('keepVisible 只保留仍可见的 BV', () {
    final selection = VideoListSelection();
    selection.ids = {'BV1', 'BV2', 'BV3'};
    selection.keepVisible(<String>['BV2', 'BV4']);
    expect(selection.ids, {'BV2'});
  });

  test('越界或无激活时 range 不改变选择', () {
    final selection = VideoListSelection();
    selection.range(
      update(anchor: 0, previous: 0, current: 1, checked: true),
      items,
    );
    expect(selection.ids, isEmpty);
    selection.active = true;
    selection.range(
      update(anchor: 0, previous: 0, current: 99, checked: true),
      items,
    );
    expect(selection.ids, isEmpty);
  });
}
