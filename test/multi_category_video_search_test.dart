import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/models/video_preview.dart';
import 'package:focubili/services/bilibili_service.dart';
import 'package:focubili/services/multi_category_video_search.dart';

/// 用固定分页数据模拟服务，验证多分类搜索的并发、去重与排序。
class _FakeService implements BilibiliService {
  _FakeService(this.pages);
  final List<VideoSearchResult> Function(int categoryId, int page) pages;
  final List<String> calls = [];

  @override
  Future<VideoSearchPage> searchVideos(
    String keyword, {
    int page = 1,
    VideoSearchFilter filter = const VideoSearchFilter(),
  }) async {
    calls.add('${filter.categoryId}:$page');
    final rows = pages(filter.categoryId ?? 0, page);
    return VideoSearchPage(
      results: rows,
      page: page,
      totalPages: 2,
      reportedPage: page,
    );
  }

  @override
  Future<VideoPreview> lookupVideo(String input) async =>
      throw UnimplementedError();

  @override
  Future<List<String>> suggestKeywords(String input) async => const [];
}

VideoSearchResult _row(String bvid, {int play = 0, int? ownerMid}) =>
    VideoSearchResult(
      bvid: bvid,
      title: bvid,
      ownerName: 'UP',
      duration: const Duration(minutes: 1),
      thumbnailUrl: '',
      publishedAt: null,
      playCount: play,
      danmakuCount: 0,
      episodeCountText: '',
      ownerMid: ownerMid ?? 0,
    );

/// 注册多分类搜索结果合并、去重与按指标排序的测试。
void main() {
  test('两个分类合并结果并按服务端位置去重', () async {
    final service = _FakeService((category, page) {
      if (page != 1) return const <VideoSearchResult>[];
      return switch (category) {
        1 => [_row('BV1xx411c7mD'), _row('BVboth000001')],
        2 => [_row('BVboth000001'), _row('BV2xx411c7mD')],
        _ => const <VideoSearchResult>[],
      };
    });
    final search = MultiCategoryVideoSearch(
      service: service,
      pool: MultiCategorySearchPool(),
      keyword: 'kw',
      filter: const VideoSearchFilter(),
      categoryIds: const [1, 2],
    );
    await search.loadNext();
    final results = search.results;
    expect(results.map((r) => r.bvid).toSet(), {
      'BV1xx411c7mD',
      'BVboth000001',
      'BV2xx411c7mD',
    });
    expect(results.length, 3); // 重复 BV 只保留一次
    expect(search.hasNext, isTrue);
  });

  test('最多播放排序按 playCount 降序', () async {
    final service = _FakeService((int category, int page) {
      if (page != 1) return const <VideoSearchResult>[];
      return category == 1
          ? [_row('BVlow', play: 5)]
          : [_row('BVhigh', play: 99)];
    });
    final search = MultiCategoryVideoSearch(
      service: service,
      pool: MultiCategorySearchPool(),
      keyword: 'kw',
      filter: const VideoSearchFilter(order: VideoSearchOrder.mostPlayed),
      categoryIds: const [1, 2],
    );
    await search.loadNext();
    expect(search.results.first.bvid, 'BVhigh');
  });

  test('分类数不在 2..5 之间时拒绝创建', () {
    expect(
      () => MultiCategoryVideoSearch(
        service: _FakeService((c, p) => const <VideoSearchResult>[]),
        pool: MultiCategorySearchPool(),
        keyword: 'k',
        filter: const VideoSearchFilter(),
        categoryIds: const [1],
      ),
      throwsArgumentError,
    );
  });

  test('分类失败可重试，失败分类集合正确', () async {
    var failOnce = true;
    final service = _FakeService((category, page) {
      if (category == 2 && failOnce) {
        failOnce = false;
        throw StateError('boom');
      }
      return page == 1
          ? <VideoSearchResult>[_row('BVcat${category}01')]
          : const <VideoSearchResult>[];
    });
    final search = MultiCategoryVideoSearch(
      service: service,
      pool: MultiCategorySearchPool(),
      keyword: 'kw',
      filter: const VideoSearchFilter(),
      categoryIds: const [1, 2],
    );
    await search.loadNext();
    expect(search.failedCategoryIds, {2});
    await search.retryFailures();
    expect(search.failedCategoryIds, isEmpty);
  });
}
