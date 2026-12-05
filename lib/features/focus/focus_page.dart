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
class FocusPage extends StatelessWidget {
  /// 创建专注页，并接收主框架的一级页面切换回调。
  const FocusPage({
    super.key,
    required this.onOpenVideo,
    required this.onOpenStatistics,
    required this.onOpenSubscriptions,
    required this.onOpenLearningList,
  });

  /// 切换到搜索一级页。
  final VoidCallback onOpenVideo;

  /// 打开本机专注统计看板。
  final VoidCallback onOpenStatistics;

  /// 切换到“关注”一级页。
  final VoidCallback onOpenSubscriptions;

  /// 切换到“清单”一级页。
  final VoidCallback onOpenLearningList;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 悬浮玻璃底栏需要采样页面真实内容；不透明底色会在底栏下露出一层遮罩。
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('专注'),
        actions: <Widget>[
          _FocusSubscriptionButton(onOpenSubscriptions: onOpenSubscriptions),
          IconButton(
            key: const Key('open-learning-list'),
            // 学习清单按钮切换到“清单”一级页。
            onPressed: onOpenLearningList,
            icon: const Icon(Icons.menu_book_rounded),
            tooltip: '学习清单',
          ),
          IconButton(
            key: const Key('open-focus-statistics'),
            // 统计按钮打开本机专注看板与统一记录管理页。
            onPressed: onOpenStatistics,
            icon: const Icon(Icons.insights_rounded),
            tooltip: '专注数据',
          ),
          IconButton(
            // 顶部打开视频函数直接切换到搜索页。
            onPressed: onOpenVideo,
            icon: const Icon(Icons.search_rounded),
            tooltip: '打开视频',
          ),
        ],
      ),
      body: HomeThemeBackground(
        child: FocusDashboard(
          key: const Key('focus-primary-page'),
          controller: FocusTimerScope.of(context),
          onOpenVideo: onOpenVideo,
          onOpenStatistics: onOpenStatistics,
          onOpenSubscriptions: onOpenSubscriptions,
          onOpenLearningList: onOpenLearningList,
          onOpenLinkedVideo: (FocusSession session) =>
              unawaited(FocusVideoLauncher.open(context, session)),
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
