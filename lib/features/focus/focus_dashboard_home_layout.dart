part of 'focus_dashboard.dart';

/// 首页的欢迎区与响应式容器；专注业务卡片继续由页面状态维护。
extension _FocusDashboardHomeLayout on _FocusDashboardState {
  /// 按当前时段给出问候语，建立学习工作台的每日开场感。
  String _homeGreeting() {
    final int hour = DateTime.now().hour;
    final String slot = hour < 6
        ? '早上好'
        : hour < 12
        ? '上午好'
        : hour < 14
        ? '中午好'
        : hour < 18
        ? '下午好'
        : '晚上好';
    return '$slot，继续学习';
  }

  /// 首页日期文案，只保留日期信息。
  String _homeTodayMeta() {
    final DateTime now = DateTime.now();
    return '${now.month} 月 ${now.day} 日';
  }

  /// 创建静态首页：品牌栏、问候、日期、订阅入口和底部两个主操作。
  Widget _buildHomeScreen(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color textColor = theme.colorScheme.onSurface;
    final Color actionColor = theme.colorScheme.primary;
    final Color actionTextColor = theme.colorScheme.onPrimary;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double horizontalPadding =
            AdaptiveLayout.centeredHorizontalPadding(
              width: constraints.maxWidth,
              maxContentWidth: AdaptiveLayout.homeContentMaxWidth,
              compact: 24,
            );
        // 首页整体套一层垂直拖动手势：向上拖动达到阈值即进入专注页。
        // 用 onVerticalDragEnd 判定，避免与内部按钮的点击冲突。
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragEnd: (DragEndDetails details) {
            // primaryVelocity 为负表示手指向上滑。
            final double velocity = details.primaryVelocity ?? 0;
            final double dragged = _homeDragExtent;
            _homeDragExtent = 0;
            // 上滑进入专注页：专注页从屏幕底部升上来，和手指方向一致。
            if (velocity < -300 || dragged > 72) {
              widget.onOpenFocus?.call();
            }
          },
          onVerticalDragUpdate: (DragUpdateDetails details) {
            // 向上拖动 delta.dy 为负，取反后累计"上拉距离"。
            _homeDragExtent += -details.delta.dy;
          },
          onVerticalDragCancel: () => _homeDragExtent = 0,
          child: Padding(
            key: const Key('focus-home-hero'),
            // 首页没有 AppBar，顶栏直接画在 body 里；这里补状态栏高度，
            // 让品牌栏不被系统状态栏压住（MainShell 不再统一做顶部避让）。
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              16 + MediaQuery.paddingOf(context).top,
              horizontalPadding,
              12 + FloatingBottomBarInset.of(context),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        key: const Key('home-open-about'),
                        onTap: () =>
                            Navigator.of(context).pushNamed(AppRoutes.about),
                        child: Text(
                          'FocuBili-UI',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: textColor,
                          ),
                        ),
                      ),
                    ),
                    _buildSubscriptionButton(),
                    IconButton(
                      key: const Key('home-profile-button'),
                      // 我的按钮函数切换到个人中心页面。
                      onPressed: widget.onOpenProfile,
                      tooltip: '我的',
                      style: IconButton.styleFrom(
                        backgroundColor: actionColor,
                        foregroundColor: actionTextColor,
                        fixedSize: const Size.square(46),
                        padding: EdgeInsets.zero,
                        shape: const CircleBorder(),
                      ),
                      icon: _buildProfileIcon(actionTextColor),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  _homeGreeting(),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _homeTodayMeta(),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                // 订阅引导位于日期下方，首次使用提示不再占据标题区域。
                Align(
                  alignment: Alignment.centerLeft,
                  child: _buildSubscriptionIntroduction(),
                ),
                const Spacer(),
                _buildHomePrimaryActions(context),
                // 保留旧入口文字节点，实际入口由上方动作行承担。
                const SizedBox.shrink(child: Text('打开视频')),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 创建首页动作行：进入独立专注页与开始搜索，保持唯一强调色。
  Widget _buildHomePrimaryActions(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool running = widget.controller.activeSession != null;
    return Row(
      children: <Widget>[
        Expanded(
          child: FilledButton.tonalIcon(
            key: const Key('home-start-focus'),
            // 首页不再内嵌专注计时，按钮和下拉手势都直接切换到专注一级页。
            onPressed: widget.onOpenFocus,
            icon: Icon(running ? Icons.adjust_rounded : Icons.timer_outlined),
            label: Text(running ? '查看专注' : '进入专注'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton.icon(
            key: const Key('home-start-search'),
            // 开始搜索按钮函数进入搜索页面，保持主题主色的唯一强调。
            onPressed: widget.onOpenVideo,
            icon: const Icon(Icons.search_rounded),
            label: const Text('开始搜索'),
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
            ),
          ),
        ),
      ],
    );
  }

  /// 创建「今日专注目标」仪表盘：今日专注分钟、目标进度与进入计时动作。
  /// 准备与计时共用同一卡片编号，切状态时不重置用户排序。
  Widget _buildFocusSessionCard(BuildContext context) {
    final activeSession = widget.controller.activeSession;
    return KeyedSubtree(
      key: _focusSessionCardKey,
      child: activeSession != null
          ? _buildActiveCard(context, activeSession)
          : _buildReadyCard(context),
    );
  }

  Widget _buildTodayGoalCard(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int todayMinutes = widget.controller.todayFocusedDuration().inMinutes;
    final double goalProgress =
        (todayMinutes / _FocusDashboardState._dailyGoalMinutes)
            .clamp(0, 1)
            .toDouble();
    final int percent = (goalProgress * 100).round();
    final bool running = widget.controller.activeSession != null;
    return Card(
      key: const Key('focus-daily-goal'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    '今日专注目标',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$todayMinutes / ${_FocusDashboardState._dailyGoalMinutes} 分钟',
                    textAlign: TextAlign.right,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: ClipRRect(
                    borderRadius: context.tokens.radii.pill,
                    child: LinearProgressIndicator(
                      value: goalProgress,
                      minHeight: 8,
                      backgroundColor: AppTheme.sunkenOf(context),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$percent%',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              key: const Key('focus-goal-start'),
              // 目标卡在专注页顶部，按钮把计时卡滚动到可见位置。
              onPressed: () => _scrollToFocusSessionCard(context),
              icon: Icon(running ? Icons.adjust_rounded : Icons.timer_outlined),
              label: Text(running ? '查看专注计时' : '开始专注'),
            ),
          ],
        ),
      ),
    );
  }

  /// 「开始专注」一步直达专注任务卡；卡片被隐藏时退回到卡片区起点。
  void _scrollToFocusSessionCard(BuildContext context) {
    final BuildContext? cardContext = _focusSessionCardKey.currentContext;
    if (cardContext != null) {
      unawaited(
        Scrollable.ensureVisible(
          cardContext,
          duration: context.tokens.motion.panel,
          curve: context.tokens.motion.easeOutCubic,
        ),
      );
      return;
    }
    if (_scrollController.hasClients) {
      unawaited(
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: context.tokens.motion.panel,
          curve: context.tokens.motion.easeOutCubic,
        ),
      );
    }
  }

  /// 创建首页账号入口的头像或主题色默认人物图标。
  Widget _buildProfileIcon(Color fallbackColor) {
    final String avatarUrl = widget.profileAvatarUrl?.trim() ?? '';
    if (avatarUrl.isEmpty) {
      return Icon(Icons.person_outline_rounded, color: fallbackColor);
    }
    return ClipOval(
      child: AppNetworkImage(
        imageUrl: avatarUrl,
        width: 46,
        height: 46,
        fit: BoxFit.cover,
        // 头像加载失败函数回退为人物图标，避免网络图片破坏按钮布局。
        errorWidget: (context, url, error) =>
            _buildProfileAvatarError(context, error, null),
      ),
    );
  }

  /// 创建头像请求失败时使用的主题色人物图标占位。
  Widget _buildProfileAvatarError(
    BuildContext context,
    Object error,
    StackTrace? stackTrace,
  ) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.primary,
      child: Icon(
        Icons.person_outline_rounded,
        color: Theme.of(context).colorScheme.onPrimary,
      ),
    );
  }

  /// 创建专注一级页的卡片列表，按今日目标、计时和历史记录顺序排列。
  Widget _buildCardsSliver(
    BuildContext context,
    FocusSession? activeSession,
    FocusSession? finishedSession,
  ) {
    return SliverLayoutBuilder(
      // 卡片区按照实际横向约束居中，容器复用外层滚动控制器。
      builder: (BuildContext context, SliverConstraints constraints) {
        final double horizontalPadding =
            AdaptiveLayout.centeredHorizontalPadding(
              width: constraints.crossAxisExtent,
              maxContentWidth: AdaptiveLayout.homeContentMaxWidth,
            );
        return SliverPadding(
          key: const Key('focus-adaptive-cards'),
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            12 + widget.topInset,
            horizontalPadding,
            32,
          ),
          sliver: SliverList.list(
            children: <Widget>[
              if (!widget.controller.isReady)
                // 骨架屏：先给出卡片的轮廓与高度，比转圈更能表达「即将出现什么」。
                const AppSkeletonList(itemCount: 3, itemHeight: 96)
              else ...<Widget>[
                // 完成卡是会话刚结束时的临时结果，固定在登记卡片之前。
                if (finishedSession != null) ...<Widget>[
                  _buildFinishedCard(context, finishedSession),
                  const SizedBox(height: 14),
                ],
                // 卡片统一走登记表，用户可拖动排序并隐藏非必需卡片。
                EditableCardBoard(
                  storageId: 'focus_dashboard.home',
                  items: _homeCardDefinitions(),
                  scrollController: _scrollController,
                  columnCount: 1,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
