import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/core/widgets/drag_selection_region.dart';
import 'package:focubili/features/common/discovery_batch_selection.dart';
import 'package:focubili/features/common/selection_range_snapshot.dart';
import 'package:focubili/features/profile/local_video_list_selection.dart';

DragSelectionUpdate upd({
  required int anchor,
  required int previous,
  required int current,
  required bool checked,
}) => (anchor: anchor, previous: previous, current: current, checked: checked);

void main() {
  group('SelectionRangeSnapshot', () {
    test('applies a range only when the projection is unchanged', () {
      final snap = SelectionRangeSnapshot();
      final ids = ['a', 'b', 'c', 'd'];
      // 起始帧建立快照
      expect(
        snap.apply(
          upd(anchor: 0, previous: 0, current: 0, checked: true),
          ids,
          <String>{},
        ),
        {'a'},
      );
      // 扩到 0..2
      expect(
        snap.apply(
          upd(anchor: 0, previous: 0, current: 2, checked: true),
          ids,
          <String>{},
        ),
        {'a', 'b', 'c'},
      );
    });

    test('returns null when the order changes mid-gesture', () {
      final snap = SelectionRangeSnapshot();
      final ids = ['a', 'b', 'c'];
      snap.apply(
        upd(anchor: 0, previous: 0, current: 0, checked: true),
        ids,
        <String>{},
      );
      // 投影变了
      final reordered = ['c', 'b', 'a'];
      expect(
        snap.apply(
          upd(anchor: 0, previous: 0, current: 1, checked: true),
          reordered,
          <String>{},
        ),
        isNull,
      );
    });

    test('uncheck removes the range', () {
      final snap = SelectionRangeSnapshot();
      final ids = ['a', 'b', 'c'];
      snap.apply(upd(anchor: 1, previous: 1, current: 1, checked: true), ids, {
        'a',
        'b',
        'c',
      });
      expect(
        snap.apply(
          upd(anchor: 1, previous: 1, current: 2, checked: false),
          ids,
          {'a', 'b', 'c'},
        ),
        {'a'},
      );
    });
  });

  group('DiscoveryBatchSelection', () {
    test('sync invalidates epoch when projection remaps', () {
      final sel = DiscoveryBatchSelection();
      sel.sync(['a', 'b', 'c']);
      final epoch0 = sel.epoch;
      sel.start('a');
      sel.sync(['x', 'b', 'c']);
      expect(sel.epoch, greaterThan(epoch0));
      expect(sel.ids, isEmpty); // 'a' 不在新投影里被移除
    });

    test('appending rows does not bump epoch', () {
      final sel = DiscoveryBatchSelection();
      sel.sync(['a', 'b']);
      final epoch0 = sel.epoch;
      sel.sync(['a', 'b', 'c']);
      expect(sel.epoch, epoch0);
    });

    test('toggle and range behave', () {
      final sel = DiscoveryBatchSelection();
      final projection = ['a', 'b', 'c', 'd'];
      sel.sync(projection);
      sel.toggle('a');
      expect(sel.ids, {'a'});
      sel.range(
        upd(anchor: 0, previous: 0, current: 0, checked: true),
        projection,
      );
      sel.range(
        upd(anchor: 0, previous: 0, current: 2, checked: true),
        projection,
      );
      expect(sel.ids, {'a', 'b', 'c'});
      sel.close();
      expect(sel.active, isFalse);
      expect(sel.ids, isEmpty);
    });
  });

  group('LocalVideoListSelection', () {
    test('project prunes ids no longer visible', () {
      final sel = LocalVideoListSelection();
      sel.project(['a', 'b']);
      sel.toggle('a');
      expect(sel.ids, {'a'});
      sel.project(['b']);
      expect(sel.ids, isEmpty);
    });

    test('start/toggle/end', () {
      final sel = LocalVideoListSelection();
      sel.project(['a', 'b', 'c']);
      sel.start('a');
      expect(sel.active, isTrue);
      expect(sel.ids, {'a'});
      sel.toggle('b');
      expect(sel.ids, {'a', 'b'});
      sel.end();
      expect(sel.active, isFalse);
      expect(sel.ids, isEmpty);
    });
  });
}
