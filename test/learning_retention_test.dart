import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/models/learning_list_entry.dart';
import 'package:focubili/models/video_preview.dart';
import 'package:focubili/services/app_behavior_preferences_service.dart';
import 'package:focubili/services/learning_list_service.dart';

VideoPreview _video(int index) => VideoPreview(
  bvid: 'BV1GJ411x7h7',
  cid: index,
  title: '视频 $index',
  ownerName: 'UP',
  parts: <VideoPart>[
    VideoPart(
      pageNumber: index,
      cid: index,
      title: 'P$index',
      duration: const Duration(minutes: 1),
    ),
  ],
);

/// 验证学习清单的 500 上限与已完成记录自动清理。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<SharedPreferences> prefs() => SharedPreferences.getInstance();

  test('已完成的记录不计入 500 条容量上限', () async {
    final SharedPreferences store = await prefs();
    final LearningListService service = LearningListService(
      preferencesLoader: () async => store,
    );

    // 加入 500 条未完成任务。
    await service.addBatch(<LearningPartSelection>[
      for (int i = 1; i <= LearningListService.maximumEntries; i++)
        LearningPartSelection(_video(i), _video(i).initialPart),
    ]);
    // 第 501 条应被拒绝。
    final LearningBatchResult rejected = await service.addBatch(
      <LearningPartSelection>[
        LearningPartSelection(_video(9999), _video(9999).initialPart),
      ],
    );
    expect(rejected.capacityExceeded, isTrue);

    // 把一条标记为已完成：容量应腾出空位。
    await service.updateProgress(
      _video(1).bvid,
      part: _video(1).initialPart,
      position: Duration.zero,
      status: LearningListStatus.completed,
    );
    final LearningBatchResult accepted = await service.addBatch(
      <LearningPartSelection>[
        LearningPartSelection(_video(9999), _video(9999).initialPart),
      ],
    );
    expect(accepted.capacityExceeded, isFalse);
    expect(accepted.addedIds.length, 1);
  });

  test('超过保留天数的已完成记录会被自动清理', () async {
    final SharedPreferences store = await prefs();
    DateTime now = DateTime(2026, 12, 1, 12);
    final LearningListService service = LearningListService(
      preferencesLoader: () async => store,
      clock: () => now,
    );

    await service.addBatch(<LearningPartSelection>[
      LearningPartSelection(_video(1), _video(1).initialPart),
      LearningPartSelection(_video(2), _video(2).initialPart),
    ]);
    // 两条都标记完成，完成时间为 now。
    await service.updateProgress(
      _video(1).bvid,
      part: _video(1).initialPart,
      position: Duration.zero,
      status: LearningListStatus.completed,
    );
    await service.updateProgress(
      _video(2).bvid,
      part: _video(2).initialPart,
      position: Duration.zero,
      status: LearningListStatus.completed,
    );

    // 默认保留 14 天；推进 15 天后读取应清理掉。
    now = now.add(const Duration(days: 15));
    final List<LearningListEntry> entries = await service.loadEntries();
    expect(
      entries.where(
        (LearningListEntry e) => e.status == LearningListStatus.completed,
      ),
      isEmpty,
    );
  });

  test('保留策略设为不清理时不删除已完成记录', () async {
    final SharedPreferences store = await prefs();
    DateTime now = DateTime(2026, 12, 1, 12);
    final AppBehaviorPreferencesService behavior =
        AppBehaviorPreferencesService(preferencesLoader: () async => store);
    await behavior.saveLearningCompletedRetentionDays(0);

    final LearningListService service = LearningListService(
      preferencesLoader: () async => store,
      behaviorPreferencesService: behavior,
      clock: () => now,
    );
    await service.addBatch(<LearningPartSelection>[
      LearningPartSelection(_video(1), _video(1).initialPart),
    ]);
    await service.updateProgress(
      _video(1).bvid,
      part: _video(1).initialPart,
      position: Duration.zero,
      status: LearningListStatus.completed,
    );

    now = now.add(const Duration(days: 400));
    final List<LearningListEntry> entries = await service.loadEntries();
    expect(entries.length, 1);
    expect(entries.first.status, LearningListStatus.completed);
  });
}
