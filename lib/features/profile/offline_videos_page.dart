import 'dart:async';

import 'package:focubili/features/common/app_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/layout/adaptive_page_frame.dart';
import '../../core/layout/adaptive_two_column_list.dart';
import '../../core/widgets/drag_selection_region.dart';
import '../../models/offline_video_download.dart';
import '../../services/cache_lifecycle.dart';
import '../../services/course_cache_library.dart';
import '../../services/offline_video_service.dart';
import '../../services/offline_download_queue.dart';
import '../../models/offline_download_task.dart';
import '../../models/video_preview.dart';
import '../classroom/course_cache_playback_page.dart';
import '../player/player_page.dart';
import 'download_queue_view.dart';
import '../../core/ui/ui.dart';

/// 同一视频的多个已缓存分 P；列表里折叠成一张卡，点开后只看这些分 P。
class _SavedParts {
  _SavedParts(List<OfflineVideoDownload> downloads)
    : videos = List<OfflineVideoDownload>.of(downloads) {
    // 旧记录可能缺分 P 元数据，从同一组的其他记录里补齐。
    final missing = <int>{for (final v in downloads) v.cid};
    for (final video in downloads) {
      for (final part in video.parts) {
        if (part.pageNumber > 0 && missing.remove(part.cid)) {
          metadata[part.cid] = part;
        }
      }
      if (missing.isEmpty) break;
    }
    videos.sort((OfflineVideoDownload a, OfflineVideoDownload b) {
      final byPage = (part(a)?.pageNumber ?? 0x7fffffff).compareTo(
        part(b)?.pageNumber ?? 0x7fffffff,
      );
      return byPage != 0 ? byPage : a.cid.compareTo(b.cid);
    });
  }

  final List<OfflineVideoDownload> videos;
  final Map<int, VideoPart> metadata = <int, VideoPart>{};

  String get bvid => videos.first.bvid;

  /// 优先使用非空的原标题，避免分享/下载时保存的占位标题覆盖真实标题。
  String get title => videos
      .map((OfflineVideoDownload v) => v.originalTitle.trim())
      .firstWhere((String t) => t.isNotEmpty, orElse: () => videos.first.title);

  VideoPart? part(OfflineVideoDownload video) => metadata[video.cid];

  int get totalBytes => videos.fold<int>(
    0,
    (int sum, OfflineVideoDownload v) => sum + v.sizeBytes,
  );
}

/// 展示已下载到本机的离线视频，并提供播放、删除和清空管理。
class OfflineVideosPage extends StatefulWidget {
  /// 创建离线缓存页；服务可注入以支持测试和安全替换。
  const OfflineVideosPage({
    super.key,
    this.offlineVideoService,
    this.downloadQueue,
    this.courseCacheLibrary,
    this.initialQueue = false,
  }) : _group = null;

  /// 只展示某个视频的已缓存分 P；由分组卡片进入。
  const OfflineVideosPage._parts({
    required OfflineVideoService this.offlineVideoService,
    required OfflineDownloadQueue this.downloadQueue,
    required _SavedParts group,
  }) : _group = group,
       courseCacheLibrary = null,
       initialQueue = false;

  /// 非空时页面只列出该分 P 组的成员。
  final _SavedParts? _group;

  final OfflineDownloadQueue? downloadQueue;

  /// 可选的课程缓存库，未传入时创建默认实例；测试可注入临时目录。
  final CourseCacheLibrary? courseCacheLibrary;
  final bool initialQueue;

  /// 可选的离线下载服务，未传入时使用设备默认实现。
  final OfflineVideoService? offlineVideoService;

  /// 创建管理离线列表读取、删除和打开播放器的状态对象。
  @override
  State<OfflineVideosPage> createState() => _OfflineVideosPageState();
}

/// 管理离线视频列表、占用空间统计和单条删除行为。
class _OfflineVideosPageState extends State<OfflineVideosPage> {
  late final OfflineVideoService _offlineVideoService;
  List<OfflineVideoDownload> _downloads = const <OfflineVideoDownload>[];
  bool _isLoading = true;
  int _totalSizeBytes = 0;
  late final OfflineDownloadQueue _queue;
  String _query = '';
  String _completedIds = '';

  /// 课程缓存库；与下载队列共享同一实例。
  late final CourseCacheLibrary _courses;
  List<CourseCacheEntry> _courseEntries = const <CourseCacheEntry>[];
  int _courseListVersion = -1;
  int _courseLoadGeneration = 0;
  String? _openingCourse;

  /// 批量选择状态：是否处于选择模式、已选身份与批量操作占用中。
  bool _selecting = false;
  bool _batchBusy = false;
  final Set<String> _selectedIds = <String>{};
  final ScrollController _selectionScrollController = ScrollController();

  /// 已缓存内容的统一身份（普通视频与课程），批量删除与范围选择都用它。
  List<String> get _visibleSelectionIds => <String>[
    ..._visibleDownloads().map(
      (OfflineVideoDownload d) => '${d.bvid}:${d.cid}',
    ),
    ..._courseEntries.map((CourseCacheEntry e) => 'course-${e.id}'),
  ];

  /// 创建页面服务并在首次进入时读取一次本机离线列表。
  @override
  void initState() {
    super.initState();
    _offlineVideoService = widget.offlineVideoService ?? OfflineVideoService();
    _queue = widget.downloadQueue ?? OfflineDownloadQueue.instance;
    _queue.addListener(_queueChanged);
    _courses = widget.courseCacheLibrary ?? CourseCacheLibrary();
    _courses.addListener(_courseChanged);
    unawaited(_initializeQueue());
    unawaited(_loadDownloads());
    // 分 P 组页面只列该组视频，不读取课程缓存。
    if (!_inGroup) unawaited(_loadCourses());
  }

  /// Loads durable tasks without treating unavailable queue storage as an empty queue.
  Future<void> _initializeQueue() async {
    try {
      await _queue.initialize();
    } catch (_) {
      if (mounted) _showMessage('下载队列读取失败，原始记录已保留。');
    }
  }

  /// Reloads the library only when finished identities change, not on each byte update.
  void _queueChanged() {
    final ids = _queue.tasks
        .where((e) => e.status == DownloadTaskStatus.completed)
        .map((e) => e.id)
        .join(',');
    if (ids != _completedIds) {
      _completedIds = ids;
      unawaited(_loadDownloads());
    }
  }

  /// Releases page listeners but deliberately leaves the shared queue running.
  @override
  void dispose() {
    _queue.removeListener(_queueChanged);
    _courses.removeListener(_courseChanged);
    _selectionScrollController.dispose();
    super.dispose();
  }

  /// 读取离线列表并统计占用空间，失败时保留上一次成功显示的数据。
  Future<void> _loadDownloads() async {
    try {
      final List<OfflineVideoDownload> downloads = await _offlineVideoService
          .loadDownloads();
      final int totalSizeBytes = await _offlineVideoService.totalSizeBytes();
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _downloads = downloads;
        _totalSizeBytes = totalSizeBytes;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showMessage('本机数据操作失败，请重试；未覆盖损坏的记录。');
      }
    }
  }

  /// 课程缓存列表变化时重新读取；版本未变则不重复刷新。
  void _courseChanged() {
    if (_courseListVersion == _courses.listVersion) return;
    _courseListVersion = _courses.listVersion;
    unawaited(_loadCourses());
  }

  /// 只读取属于当前本机账号、且确实有媒体的课程条目。
  Future<void> _loadCourses() async {
    final int generation = ++_courseLoadGeneration;
    _courseListVersion = _courses.listVersion;
    try {
      final int? mid = await _courses.access.currentLocalMid();
      if (!mounted || generation != _courseLoadGeneration) return;
      final List<CourseCacheEntry> rows = mid == null
          ? const <CourseCacheEntry>[]
          : (await _courses.entries())
                .where((CourseCacheEntry e) => e.hasMedia && e.mid == mid)
                .toList();
      if (!mounted || generation != _courseLoadGeneration) return;
      setState(() => _courseEntries = rows);
    } catch (_) {
      // 读取失败保留上一次成功的列表，避免清空用户可见内容。
    }
  }

  /// 打开课程缓存；不可用时提示返回视频页重新下载。
  Future<void> _openCourse(CourseCacheEntry entry) async {
    if (_openingCourse != null) return;
    final int rev = CacheLifecycle.account.value;
    bool valid() => mounted && rev == CacheLifecycle.account.value;
    if (!_courses.isUsable(entry)) {
      _showMessage('课程缓存需要联网复核，请回到课程页重新下载。');
      return;
    }
    setState(() => _openingCourse = entry.id);
    try {
      final opened = await _courses.open(entry);
      // 等待期间账号可能切换或页面已关闭，此时不能再使用 context。
      if (!valid() || !mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) =>
              CourseCachePlaybackPage(library: _courses, entry: opened.entry),
        ),
      );
    } on CourseCacheFailure catch (error) {
      if (valid()) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _openingCourse = null);
    }
  }

  /// 删除单个课程缓存；确认后才真正移除。
  Future<void> _deleteCourse(CourseCacheEntry entry) async {
    final int rev = CacheLifecycle.account.value;
    final bool confirmed =
        await showAppGlassDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) => AppGlassAlertDialog(
            title: '删除课程缓存',
            content: '删除《${entry.courseTitle}》的离线缓存？',
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('删除'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !mounted || rev != CacheLifecycle.account.value) return;
    try {
      await _courses.remove(entry);
      await _loadCourses();
      await _queue.reconcileCompleted();
      if (mounted && rev == CacheLifecycle.account.value) {
        _showMessage('已删除课程缓存');
      }
    } on CourseCacheFailure catch (error) {
      if (mounted && rev == CacheLifecycle.account.value) {
        _showMessage(error.message);
      }
    }
  }

  /// 创建课程缓存卡片：标题、章节与占用空间。
  Widget _buildCourseCard(CourseCacheEntry entry) {
    final bool usable = _courses.isUsable(entry);
    final bool opening = _openingCourse == entry.id;
    return Card(
      key: Key('offline-course-${entry.id}'),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: const Icon(Icons.school_outlined),
        title: Text(entry.courseTitle),
        subtitle: Text(
          usable ? entry.chapterTitle : '${entry.chapterTitle} · 需联网复核',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(_formatBytes(entry.videoBytes + entry.audioBytes)),
            IconButton(
              key: Key('delete-course-${entry.id}'),
              tooltip: '删除课程缓存',
              onPressed: () => unawaited(_deleteCourse(entry)),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        onTap: opening ? null : () => unawaited(_openCourse(entry)),
      ),
    );
  }

  /// 当前页面是否只展示一个分 P 组。
  bool get _inGroup => widget._group != null;

  /// 把已缓存视频按 BV 号聚合成行：同一视频有多个分 P 时折叠成一张分组卡。
  List<Object> _rows(List<OfflineVideoDownload> visible) {
    final source = _inGroup ? widget._group!.videos : visible;
    final byBvid = <String, List<OfflineVideoDownload>>{};
    for (final video in source) {
      (byBvid[video.bvid] ??= <OfflineVideoDownload>[]).add(video);
    }
    return <Object>[
      for (final videos in byBvid.values)
        if (!_inGroup && videos.length > 1) _SavedParts(videos) else ...videos,
    ];
  }

  /// 按当前搜索词过滤本机离线视频，供列表与批量选择共用。
  List<OfflineVideoDownload> _visibleDownloads() {
    final String needle = _query.trim().toLowerCase();
    if (needle.isEmpty) return _downloads;
    return _downloads
        .where(
          (OfflineVideoDownload e) => '${e.title} ${e.ownerName} ${e.bvid}'
              .toLowerCase()
              .contains(needle),
        )
        .toList();
  }

  /// 进入或退出批量选择；退出时清空已选。
  void _beginSelection([String? id]) {
    if (_selecting || _batchBusy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _selecting = true;
      if (id != null) _selectedIds.add(id);
    });
  }

  void _endSelection() {
    if (_batchBusy || !_selecting) return;
    setState(() {
      _selecting = false;
      _selectedIds.clear();
    });
  }

  void _setChecked(String id, bool value) {
    if (value) {
      _selectedIds.add(id);
    } else {
      _selectedIds.remove(id);
    }
  }

  /// 拖动选择区域时按行区间勾选。
  void _selectRange(DragSelectionUpdate change, List<String> visible) {
    if (!_selecting || _batchBusy) return;
    final int a = change.previous, b = change.current;
    final int start = a < b ? a : b;
    final int end = a > b ? a : b;
    setState(() {
      for (int i = start; i <= end && i < visible.length; i++) {
        _setChecked(visible[i], change.checked);
      }
    });
  }

  /// 删除所选：普通视频走离线服务，课程走缓存库，最后同步下载队列。
  Future<void> _deleteSelected() async {
    if (!_selecting || _batchBusy || _selectedIds.isEmpty) return;
    final int account = CacheLifecycle.account.value;
    final List<OfflineVideoDownload> videos = _downloads
        .where(
          (OfflineVideoDownload d) =>
              _selectedIds.contains('${d.bvid}:${d.cid}'),
        )
        .toList();
    final List<CourseCacheEntry> courses = _courseEntries
        .where((CourseCacheEntry e) => _selectedIds.contains('course-${e.id}'))
        .toList();
    final int total = videos.length + courses.length;
    if (total == 0) return;
    setState(() => _batchBusy = true);
    try {
      final bool confirmed =
          await showAppGlassDialog<bool>(
            context: context,
            builder: (BuildContext dialogContext) => AppGlassAlertDialog(
              title: '删除所选离线缓存',
              content: '将删除本机的 $total 条所选缓存，且无法恢复。',
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('取消'),
                ),
                FilledButton(
                  key: const Key('confirm-delete-offline-selection'),
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text('删除'),
                ),
              ],
            ),
          ) ??
          false;
      if (!confirmed || !mounted) return;
      final Set<String> removedTaskIds = <String>{};
      String? failure;
      for (final OfflineVideoDownload video in videos) {
        if (!mounted) return;
        try {
          if (await _offlineVideoService.delete(video.bvid, cid: video.cid)) {
            removedTaskIds.add('${video.bvid}:${video.cid}');
          } else {
            failure ??= '部分缓存已不存在。';
          }
        } on OfflineVideoException catch (error) {
          failure ??= error.message;
        } catch (_) {
          failure ??= '部分缓存操作失败，请重试。';
        }
      }
      if (account != CacheLifecycle.account.value) {
        failure ??= '账号已变化，未继续删除课程缓存。';
      } else {
        for (final CourseCacheEntry entry in courses) {
          if (!mounted) return;
          try {
            await _courses.remove(entry);
          } on CourseCacheFailure catch (error) {
            failure ??= error.message;
          } catch (_) {
            failure ??= '部分课程缓存删除失败。';
          }
        }
      }
      await _loadDownloads();
      await _loadCourses();
      try {
        await _queue.reconcileDeleted(removedTaskIds);
      } catch (_) {
        failure ??= '下载队列未能同步。';
      }
      if (!mounted) return;
      setState(() {
        _selecting = false;
        _selectedIds.clear();
      });
      _showMessage(failure ?? '已删除所选离线缓存');
    } finally {
      if (mounted) setState(() => _batchBusy = false);
    }
  }

  /// 打开离线播放页，返回后保留当前列表。
  Future<void> _playDownload(OfflineVideoDownload download) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => PlayerPage(
          video: download.toPreview(),
          initialPartCid: download.cid,
          forceOffline: true,
          offlineVideoService: _offlineVideoService,
          downloadQueue: _queue,
        ),
      ),
    );
  }

  /// 确认后删除一条离线视频。
  Future<void> _deleteDownload(OfflineVideoDownload download) async {
    try {
      final bool? confirmed = await showAppGlassDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) => AppGlassAlertDialog(
          title: '删除离线视频',
          content: '将删除“${download.title}”的离线缓存，且无法恢复。',
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('删除'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) {
        return;
      }
      final bool deleted = await _offlineVideoService.delete(
        download.bvid,
        cid: download.cid,
      );
      if (!mounted) {
        return;
      }
      if (!deleted) {
        _showMessage('删除失败，请稍后重试。');
        return;
      }
      await _queue.remove('${download.bvid}:${download.cid}');
      await _loadDownloads();
      _showMessage('已删除离线缓存');
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showMessage('本机数据操作失败，请重试；未覆盖损坏的记录。');
      }
    }
  }

  /// 确认后清空全部离线缓存。
  Future<void> _clearAll() async {
    try {
      if (_downloads.isEmpty) {
        return;
      }
      final bool? confirmed = await showAppGlassDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) => AppGlassAlertDialog(
          title: '清空离线缓存',
          content: '将删除全部 ${_downloads.length} 条离线视频，且无法恢复。',
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('清空'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) {
        return;
      }
      final bool cleared = await _offlineVideoService.clearAll();
      await _queue.reconcileCompleted();
      if (!mounted) {
        return;
      }
      if (!cleared) {
        _showMessage('清空失败，请稍后重试。');
        return;
      }
      await _loadDownloads();
      _showMessage('已清空离线缓存');
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showMessage('本机数据操作失败，请重试；未覆盖损坏的记录。');
      }
    }
  }

  /// 把字节数格式化为人类可读的大小文本。
  String _formatBytes(int bytes) {
    if (bytes >= 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
    }
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '$bytes B';
  }

  /// 显示统一持续三秒的轻量提示。
  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: context.tokens.motion.snackBar,
        ),
      );
  }

  /// 创建封面缩略图，失败时显示固定占位图标。
  Widget _buildThumbnail(OfflineVideoDownload download) {
    return SizedBox(
      width: 112,
      height: 70,
      child: ClipRRect(
        borderRadius: context.tokens.radii.chip,
        child: download.coverUrl.isEmpty
            ? ColoredBox(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: const Icon(Icons.offline_pin_rounded),
              )
            : AppNetworkImage(
                imageUrl: download.coverUrl,
                httpHeaders: const <String, String>{
                  'Referer': 'https://www.bilibili.com/',
                },
                fit: BoxFit.cover,
                memCacheWidth: 256,
                placeholder: (BuildContext context, String url) => ColoredBox(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                ),
                errorWidget: (BuildContext context, String url, Object error) =>
                    ColoredBox(
                      color: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerHighest,
                      child: const Icon(Icons.broken_image_outlined),
                    ),
              ),
      ),
    );
  }

  /// 创建单个离线视频卡片，点击进入播放器并提供删除入口。
  /// 打开某个分 P 组：复用同一页面，只列出该组的缓存分 P。
  Future<void> _openGroup(_SavedParts group) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => OfflineVideosPage._parts(
          offlineVideoService: _offlineVideoService,
          downloadQueue: _queue,
          group: group,
        ),
      ),
    );
    if (mounted) await _loadDownloads();
  }

  /// 分组卡：标题、UP 主、已缓存分 P 数与合计占用。
  Widget _buildGroupCard(_SavedParts group) {
    final OfflineVideoDownload cover = group.videos.firstWhere(
      (OfflineVideoDownload v) => v.coverUrl.isNotEmpty,
      orElse: () => group.videos.first,
    );
    return Card(
      key: Key('offline-group-${group.bvid}'),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: SizedBox(
          width: 56,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              _buildThumbnail(cover),
              // 角标提示这是一组合集，而不是单个分 P。
              Positioned(
                right: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    borderRadius: context.tokens.radii.xs,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1,
                    ),
                    child: Text(
                      '${group.videos.length}P',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        title: Text(group.title, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${group.videos.length} 个分 P 已缓存 · ${_formatBytes(group.totalBytes)}',
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => unawaited(_openGroup(group)),
      ),
    );
  }

  Widget _buildDownloadCard(OfflineVideoDownload download) {
    final String selectionId = '${download.bvid}:${download.cid}';
    final bool checked = _selectedIds.contains(selectionId);
    return Card(
      key: Key('offline-video-${download.bvid}-${download.cid}'),
      color: checked ? Theme.of(context).colorScheme.secondaryContainer : null,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // 选择模式下点击是勾选，否则照常播放。
        onTap: _batchBusy
            ? null
            : _selecting
            ? () => setState(() => _setChecked(selectionId, !checked))
            : () => _playDownload(download),
        onLongPress: _selecting || _batchBusy
            ? null
            : () => _beginSelection(selectionId),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: <Widget>[
              if (_selecting) ...<Widget>[
                Checkbox(
                  key: Key('offline-select-${download.bvid}-${download.cid}'),
                  value: checked,
                  onChanged: _batchBusy
                      ? null
                      : (bool? value) => setState(
                          () => _setChecked(selectionId, value ?? false),
                        ),
                ),
                const SizedBox(width: 4),
              ],
              _buildThumbnail(download),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      download.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      download.ownerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      download.partLabel,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      '${download.qualityLabel} · ${_formatBytes(download.sizeBytes)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                key: Key(
                  'delete-offline-video-${download.bvid}-${download.cid}',
                ),
                tooltip: '删除',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => unawaited(_deleteDownload(download)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 根据加载状态和空数据创建页面主体。
  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_downloads.isEmpty && _courseEntries.isEmpty) {
      return const Center(
        key: Key('offline-videos-empty'),
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(Icons.offline_pin_outlined, size: 44),
                SizedBox(height: 12),
                Text('还没有离线缓存'),
                SizedBox(height: 6),
                Text('在看视频时点击下载，即可在无网络时播放', textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      );
    }
    final needle = _query.trim().toLowerCase();
    final visible = _visibleDownloads();
    if (visible.isEmpty && _courseEntries.isEmpty && needle.isNotEmpty) {
      return const Center(child: Text('没有匹配的离线视频'));
    }
    final rows = _rows(visible);
    final selectionIds = _visibleSelectionIds;
    return RefreshIndicator(
      onRefresh: _loadDownloads,
      child: DragSelectionRegion(
        controller: _selectionScrollController,
        itemCount: rows.length + _courseEntries.length,
        // 只有处于选择模式时才允许拖动区间勾选。
        enabled: _selecting && !_batchBusy,
        checkedAt: (int index) => _selectedIds.contains(selectionIds[index]),
        onDragUpdate: (DragSelectionUpdate change) =>
            _selectRange(change, selectionIds),
        builder: (BuildContext context, bool dragging) => AdaptiveTwoColumnList(
          key: const Key('offline-videos-list'),
          controller: _selectionScrollController,
          // 拖动选择时冻结滚动，避免选择手势被列表带走。
          physics: dragging
              ? const NeverScrollableScrollPhysics()
              : const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          // 课程缓存排在本机离线视频之后，两者共用同一列表与下拉刷新。
          itemCount: rows.length + _courseEntries.length,
          mainAxisSpacing: 8,
          itemBuilder: (BuildContext context, int index) {
            if (index >= rows.length) {
              return _buildCourseCard(_courseEntries[index - rows.length]);
            }
            final row = rows[index];
            return row is _SavedParts
                ? _buildGroupCard(row)
                : _buildDownloadCard(row as OfflineVideoDownload);
          },
        ),
      ),
    );
  }

  /// 创建离线缓存页标题、清空入口和内容区域。
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialQueue ? 1 : 0,
      child: Scaffold(
        appBar: AppBar(
          // 分 P 组页面用视频名做标题，避免看起来和总列表一样。
          title: Text(_inGroup ? widget._group!.title : '离线缓存'),
          // 分 P 组页面只有一个内容区，不显示「已缓存 / 下载队列」切换。
          bottom: _inGroup
              ? null
              : const TabBar(
                  tabs: [
                    Tab(text: '已缓存'),
                    Tab(text: '下载队列'),
                  ],
                ),
          actions: <Widget>[
            // 选择模式下顶栏换成批量操作，避免与单条操作混淆。
            if (_selecting) ...<Widget>[
              Text('${_selectedIds.length} 项已选'),
              const SizedBox(width: 8),
              IconButton(
                key: const Key('delete-offline-selection'),
                tooltip: '删除所选',
                onPressed: _batchBusy || _selectedIds.isEmpty
                    ? null
                    : () => unawaited(_deleteSelected()),
                icon: const Icon(Icons.delete_outline),
              ),
              IconButton(
                key: const Key('cancel-offline-selection'),
                tooltip: '取消选择',
                onPressed: _batchBusy ? null : _endSelection,
                icon: const Icon(Icons.close),
              ),
            ] else ...<Widget>[
              if (_downloads.isNotEmpty)
                IconButton(
                  key: const Key('clear-offline-videos'),
                  tooltip: '清空全部',
                  onPressed: () => unawaited(_clearAll()),
                  icon: const Icon(Icons.delete_sweep_outlined),
                ),
              if (_downloads.isNotEmpty || _courseEntries.isNotEmpty)
                IconButton(
                  key: const Key('begin-offline-selection'),
                  tooltip: '批量选择',
                  onPressed: () => _beginSelection(),
                  icon: const Icon(Icons.checklist_rounded),
                ),
            ],
          ],
        ),
        body: AdaptivePageFrame(
          maxWidth: 1180,
          child: LayoutBuilder(
            builder: (context, constraints) => Column(
              children: <Widget>[
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: constraints.maxHeight * .45,
                  ),
                  child: SingleChildScrollView(
                    key: const Key('offline-toolbar-scroll'),
                    child: Column(
                      children: [
                        _buildToolbar(),
                        ListenableBuilder(
                          listenable: _queue,
                          builder: (context, _) => _queue.storageError == null
                              ? const SizedBox.shrink()
                              : Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    8,
                                    16,
                                    0,
                                  ),
                                  child: Text(
                                    _queue.storageError!,
                                    style: TextStyle(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.error,
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _buildBody(),
                      DownloadQueueView(queue: _queue, query: _query),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 宽窗口合并搜索和空间摘要，窄窗口自然分行；工具区可滚动以给矮窗口保留列表高度。
  Widget _buildToolbar() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final search = TextField(
          key: const Key('offline-search'),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: '搜索离线视频或下载任务',
          ),
          onChanged: (value) => setState(() => _query = value),
        );
        final summary = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.offline_pin_rounded, size: 18),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                '共 ${_downloads.length} 条 · ${_formatBytes(_totalSizeBytes)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        );
        if (constraints.maxWidth >= 640) {
          return Row(
            children: [
              Expanded(flex: 3, child: search),
              const SizedBox(width: 24),
              Flexible(child: summary),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [search, const SizedBox(height: 12), summary],
        );
      },
    ),
  );
}
