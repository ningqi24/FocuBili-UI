import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/widgets/home_theme_background.dart';
import '../../models/focus_session.dart';
import '../../services/subscription_service.dart';
import 'focus_dashboard.dart';
import 'focus_timer_scope.dart';
import 'focus_video_launcher.dart';

/// 独立“专注”一级页面，与首页共用同一个应用级计时控制器。
///
/// 该页与“我的”页对等：由本页持有 [Scaffold] + [AppBar] 的页面骨架，
/// 内部 [FocusDashboard] 只负责专注内容，不再自带一份页头。
class FocusPage extends StatefulWidget {
  /// 创建专注页，并接收主框架的一级页面切换回调。
  const FocusPage({
    super.key,
    required this.onOpenVideo,
    required this.onOpenStatistics,
    required this.onOpenSubscriptions,
    required this.onOpenLearningList,
    this.onBackToHome,
  });

  /// 下滑手势回到首页；为空时禁用该手势。
  final VoidCallback? onBackToHome;

  /// 切换到搜索一级页。
  final VoidCallback onOpenVideo;

  /// 打开本机专注统计看板。
  final VoidCallback onOpenStatistics;

  /// 切换到“关注”一级页。
  final VoidCallback onOpenSubscriptions;

  /// 切换到“清单”一级页。
  final VoidCallback onOpenLearningList;

  @override
  State<FocusPage> createState() => _FocusPageState();
}

/// 专注页状态：记录下滑手势的累计位移，判断是否返回首页。
class _FocusPageState extends State<FocusPage> {
  /// 下滑手势累计的向下位移。
  double _dragExtent = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 与“我的”页保持一致：使用主题底色。透明会让玻璃下方的采样区无内容可采，
      // 反而在底栏下显出一层暗色遮罩。
      appBar: AppBar(
        title: const Text('专注'),
        actions: <Widget>[
          _FocusSubscriptionButton(
            onOpenSubscriptions: widget.onOpenSubscriptions,
          ),
          IconButton(
            key: const Key('open-learning-list'),
            // 学习清单按钮切换到“清单”一级页。
            onPressed: widget.onOpenLearningList,
            icon: const Icon(Icons.menu_book_rounded),
            tooltip: '学习清单',
          ),
          IconButton(
            key: const Key('open-focus-statistics'),
            // 统计按钮打开本机专注看板与统一记录管理页。
            onPressed: widget.onOpenStatistics,
            icon: const Icon(Icons.insights_rounded),
            tooltip: '专注数据',
          ),
          IconButton(
            // 顶部打开视频函数直接切换到搜索页。
            onPressed: widget.onOpenVideo,
            icon: const Icon(Icons.search_rounded),
            tooltip: '打开视频',
          ),
        ],
      ),
      // 下滑手势返回首页；与首页上滑进入专注互为反向动作。
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragUpdate: (DragUpdateDetails details) {
          _dragExtent += details.delta.dy;
        },
        onVerticalDragCancel: () => _dragExtent = 0,
        onVerticalDragEnd: (DragEndDetails details) {
          final double velocity = details.primaryVelocity ?? 0;
          final double dragged = _dragExtent;
          _dragExtent = 0;
          // 快速下滑或累计下拉足够距离才返回，避免和内部滚动冲突。
          if (velocity > 300 || dragged > 96) {
            widget.onBackToHome?.call();
          }
        },
        child: HomeThemeBackground(
          child: FocusDashboard(
            key: const Key('focus-primary-page'),
            controller: FocusTimerScope.of(context),
            onOpenVideo: widget.onOpenVideo,
            onOpenStatistics: widget.onOpenStatistics,
            onOpenSubscriptions: widget.onOpenSubscriptions,
            onOpenLearningList: widget.onOpenLearningList,
            onOpenLinkedVideo: (FocusSession session) =>
                unawaited(FocusVideoLauncher.open(context, session)),
          ),
        ),
      ),
    );
  }
}

/// 专注页顶部的“焦点订阅”入口，仅在订阅开启且有需要时显示未读徽标。
class _FocusSubscriptionButton extends StatelessWidget {
  const _FocusSubscriptionButton({required this.onOpenSubscriptions});

  final VoidCallback onOpenSubscriptions;

  @override
  Widget build(BuildContext context) {
    final SubscriptionService service = SubscriptionService.instance;
    return ListenableBuilder(
      listenable: service,
      builder: (BuildContext context, Widget? child) {
        if (!service.enabled) {
          return const SizedBox.shrink();
        }
        return IconButton(
          key: const Key('home-subscription-button'),
          tooltip: '焦点订阅',
          icon: Badge(
            label: Text('${service.unreadCount}'),
            isLabelVisible: service.unreadCount > 0,
            child: const Icon(Icons.rss_feed),
          ),
          onPressed: onOpenSubscriptions,
        );
      },
    );
  }
}
