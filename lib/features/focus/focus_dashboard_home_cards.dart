part of 'focus_dashboard.dart';

/// 统一登记首页下方卡片；新增功能只需在登记表追加一个稳定编号。
extension _FocusDashboardHomeCards on _FocusDashboardState {
  /// 始终登记全部编号，暂时不可用的卡片只暂停显示而不删除用户顺序。
  List<DashboardCardDefinition> _homeCardDefinitions() {
    final bool ready = widget.controller.isReady;
    return <DashboardCardDefinition>[
      DashboardCardDefinition(
        id: 'home.today_goal',
        title: '今日目标',
        icon: Icons.flag_outlined,
        required: true,
        available: ready,
        builder: (_) => _buildTodayGoalCard(context),
      ),
      DashboardCardDefinition(
        id: 'home.continue_learning',
        title: '继续学习',
        icon: Icons.play_circle_outline_rounded,
        available: widget.continueLearningCard != null,
        // 继续学习卡由外层服务维护加载、空状态和任务卡片。
        builder: (_) => widget.continueLearningCard ?? const SizedBox.shrink(),
      ),
      DashboardCardDefinition(
        id: 'home.today_summary',
        title: '今日专注',
        icon: Icons.timelapse_rounded,
        required: true,
        available: ready,
        builder: (_) => _buildTodaySummary(context),
      ),
      DashboardCardDefinition(
        id: 'home.focus_session',
        title: '专注计时',
        icon: Icons.timer_outlined,
        required: true,
        available: ready,
        // 同一编号在准备与计时状态间切换，不因状态变化重置位置。
        builder: (_) => _buildFocusSessionCard(context),
      ),
      DashboardCardDefinition(
        id: 'home.recent_history',
        title: '最近专注',
        icon: Icons.history_rounded,
        available: ready,
        builder: (_) => _buildRecentHistory(context),
      ),
    ];
  }
}
