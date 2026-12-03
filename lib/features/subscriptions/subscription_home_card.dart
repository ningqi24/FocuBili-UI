import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/content_blocklist.dart';
import '../../models/subscription.dart';
import '../../models/video_preview.dart';
import '../../services/bilibili_service.dart';
import '../../services/content_blocklist_service.dart';
import '../../services/subscription_service.dart';
import '../common/discovery_blocklist.dart';
import '../player/player_page.dart';
import 'subscription_feed_tile.dart';
import 'subscription_updates_page.dart';

/// Reads the same feed as the subscription page. Lifecycle polling remains
/// owned by the app; mounting or rebuilding a home card never starts a poll.
class SubscriptionHomeCard extends StatefulWidget {
  const SubscriptionHomeCard({
    super.key,
    this.service,
    this.videoService,
    this.playerBuilder,
    this.onOpenFeed,
  });
  final SubscriptionService? service;
  final BilibiliService? videoService;
  final Widget Function(VideoPreview video)? playerBuilder;

  /// 外层主框架切到“关注”一级页的回调；为空时退回本页自己的路由跳转。
  final VoidCallback? onOpenFeed;

  @override
  State<SubscriptionHomeCard> createState() => _SubscriptionHomeCardState();
}

class _SubscriptionHomeCardState extends State<SubscriptionHomeCard> {
  late final _service = widget.service ?? SubscriptionService.instance;
  late final _videos = widget.videoService ?? BilibiliVideoInfoService();
  bool _opening = false;
  ContentBlocklist _blocklist = const ContentBlocklist();

  @override
  void initState() {
    super.initState();
    unawaited(_service.initialize());
    unawaited(_loadBlocklist());
    ContentBlocklistService.changes.addListener(_reloadBlocklist);
  }

  /// 读取本机内容屏蔽规则；屏蔽页修改后通过 changes 通知刷新。
  Future<void> _loadBlocklist() async {
    final ContentBlocklist list = await const ContentBlocklistService().load();
    if (mounted) setState(() => _blocklist = list);
  }

  void _reloadBlocklist() {
    unawaited(_loadBlocklist());
  }

  /// 订阅条目是否被本机内容屏蔽命中。
  bool _isBlocked(SubscriptionFeedItem item) =>
      _blocklist.isNotEmpty && blocksSubscriptionUpdate(_blocklist, item);

  @override
  void dispose() {
    ContentBlocklistService.changes.removeListener(_reloadBlocklist);
    super.dispose();
  }

  void _openFeed() => widget.onOpenFeed != null
      ? widget.onOpenFeed!()
      : Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => SubscriptionUpdatesPage(
              service: _service,
              videoService: _videos,
            ),
          ),
        );

  Future<void> _open(SubscriptionFeedItem item) async {
    if (_opening || _isBlocked(item)) return;
    setState(() => _opening = true);
    try {
      final video = await _videos.lookupVideo(item.bvid);
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) =>
              widget.playerBuilder?.call(video) ??
              PlayerPage(video: video, bilibiliService: _videos),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('暂时无法打开视频，请稍后重试。')));
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _service,
    builder: (context, _) {
      final feed = _service.feed;
      final visible = _blocklist.isNotEmpty
          ? feed.where((item) => !_isBlocked(item)).toList()
          : feed;
      final items = visible.take(3).toList();
      final hidden = feed.length - visible.length;
      return Card(
        key: const Key('home-subscription-card'),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
              child: Row(
                children: [
                  const Icon(Icons.rss_feed_rounded),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '焦点订阅',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: '刷新焦点订阅',
                    onPressed: !_service.enabled || _service.refreshing
                        ? null
                        : () => unawaited(_service.refresh(manual: true)),
                    icon: const Icon(Icons.refresh),
                  ),
                  IconButton(
                    tooltip: '查看全部订阅更新',
                    onPressed: _openFeed,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                '最近收到 · ${_service.unreadCount} 条未读',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            if (_service.refreshing || _opening)
              const LinearProgressIndicator(),
            if (_service.storageError != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(_service.storageError!),
              ),
            if (hidden > 0) DiscoveryBlocklistNotice(hiddenCount: hidden),
            if (items.isEmpty && hidden == 0)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _service.enabled
                          ? '还没有收到更新。新内容会自动出现在这里。'
                          : '选择感兴趣的 UP 主或合集，在首页接收更新。',
                    ),
                    TextButton(
                      onPressed: _openFeed,
                      child: Text(_service.enabled ? '查看订阅' : '设置焦点订阅'),
                    ),
                  ],
                ),
              ),
            // 更新横滑降噪：等宽卡片横向排列，全部条目一次构建，纵向自然收高。
            if (items.isNotEmpty)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    for (int index = 0; index < items.length; index++) ...[
                      if (index > 0) const SizedBox(width: 8),
                      SizedBox(
                        width: 248,
                        child: SubscriptionFeedTile(
                          item: items[index],
                          compact: true,
                          onTap: _opening
                              ? null
                              : () => unawaited(_open(items[index])),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 4),
          ],
        ),
      );
    },
  );
}
