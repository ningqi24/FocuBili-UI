import 'package:focubili/features/common/app_network_image.dart';
import '../../services/subscription_service.dart';
import '../subscriptions/subscription_updates_page.dart';
import '../subscriptions/subscription_introduction.dart';
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show SliverConstraints;

import '../../core/layout/adaptive_layout.dart';
import '../../core/layout/floating_bottom_bar_inset.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/editable_card_board.dart';
import 'home_collection_card.dart';
import '../../services/dashboard_layout_service.dart';
import '../../models/focus_session.dart';
import 'custom_focus_duration_dialog.dart';
import 'focus_do_not_disturb.dart';
import 'focus_interruption_dialog.dart';
import 'focus_timer_controller.dart';
import '../../core/ui/ui.dart';

part 'focus_dashboard_home_layout.dart';
part 'focus_dashboard_home_cards.dart';

/// 专注台：传入个人入口时作为首页，否则是独立专注一级页面。
class FocusDashboard extends StatefulWidget {
  /// 创建专注台，并接收打开视频、个人中心和统计页面的回调。
  const FocusDashboard({
    super.key,
    required this.controller,
    required this.onOpenVideo,
    required this.onOpenStatistics,
    this.onOpenProfile,
    this.profileAvatarUrl,
    this.onOpenLinkedVideo,
    this.continueLearningCard,
    this.onOpenLearningList,
    this.onOpenFocus,
    this.onOpenSubscriptions,
    this.layoutService,
    this.subscriptionService,
    this.onPullDownToDismiss,
    this.topInset = 0,
  });

  /// 列表已在顶部时继续下拉触发的回调；为空表示不支持该手势。
  final VoidCallback? onPullDownToDismiss;

  /// 滚动内容顶部的额外留白，用于让叠加式玻璃顶栏盖在上方。
  ///
  /// 必须作用在滚动视图内部的 sliver 上：包在外层会把滚动视图的绘制边界
  /// 整体下移，内容就再也滚不到顶栏后面，模糊也就没有可采样的对象。
  final double topInset;

  final FocusTimerController controller;
  final VoidCallback onOpenVideo;
  final VoidCallback onOpenStatistics;
  final VoidCallback? onOpenProfile;

  /// 已确认登录账号的头像地址；为空时显示主题色人物图标。
  final String? profileAvatarUrl;
  final ValueChanged<FocusSession>? onOpenLinkedVideo;

  /// 首页传入的单条继续学习卡片；为空时保持原有专注首页布局。
  final Widget? continueLearningCard;

  /// 打开完整学习清单的回调，由外层首页决定页面和本机服务实例。
  final VoidCallback? onOpenLearningList;

  /// 首页进入独立专注页的回调；为空时首页不绘制专注入口。
  final VoidCallback? onOpenFocus;

  /// 打开焦点订阅更新页的回调；为空时退回本页自己的路由跳转。
  final VoidCallback? onOpenSubscriptions;

  /// 可注入的首页布局存储，业务服务和专注计时不受布局编辑影响。
  final DashboardLayoutService? layoutService;
  final SubscriptionService? subscriptionService;

  /// 创建保存目标输入和预设时长选择的页面状态。
  @override
  State<FocusDashboard> createState() => _FocusDashboardState();
}

/// 管理专注台表单输入、确认弹窗和计时操作反馈。
class _FocusDashboardState extends State<FocusDashboard> {
  static const List<int> _presetMinutes = <int>[25, 45, 60];

  /// 每日专注目标（分钟），专注页「今日专注目标」仪表盘的进度基准。
  static const int _dailyGoalMinutes = 150;

  final TextEditingController _goalController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  /// 首页下拉手势累计的向下位移，用于判断是否达到进入专注页的阈值。
  double _homeDragExtent = 0;

  /// 专注页在列表顶部继续下拉的累计位移，用于判断是否返回首页。
  double _pullDownExtent = 0;

  /// 记录本次拖动开始时列表是否已在顶部，只在顶部起手才允许下拉返回。
  bool _pullDownArmed = false;

  /// 专注任务卡片的定位键，供目标卡按钮一步滚动直达。
  final GlobalKey _focusSessionCardKey = GlobalKey(
    debugLabel: 'focus-session-card',
  );

  late final DashboardLayoutService _homeLayouts =
      widget.layoutService ?? DashboardLayoutService();
  late final SubscriptionService _subscriptions =
      widget.subscriptionService ?? SubscriptionService.instance;
  void _subscriptionChanged() {
    if (mounted) setState(() {});
  }

  Widget _buildSubscriptionIntroduction() => SubscriptionIntroduction(
    service: _subscriptions,
    layoutService: _homeLayouts,
    onEnabled: () {
      if (mounted) setState(() {});
    },
  );
  int _selectedMinutes = 25;

  Widget _buildSubscriptionButton() => ListenableBuilder(
    listenable: _subscriptions,
    builder: (context, _) {
      final service = _subscriptions;
      if (!service.enabled) return const SizedBox.shrink();
      return IconButton(
        key: const Key('home-subscription-button'),
        tooltip: '焦点订阅',
        icon: Badge(
          label: Text('${service.unreadCount}'),
          isLabelVisible: service.unreadCount > 0,
          child: const Icon(Icons.rss_feed),
        ),
        onPressed:
            widget.onOpenSubscriptions ??
            () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) =>
                    SubscriptionUpdatesPage(service: _subscriptions),
              ),
            ),
      );
    },
  );

  /// 监听目标文字变化，使开始按钮能立即更新可用状态。
  @override
  void initState() {
    super.initState();
    _subscriptions.addListener(_subscriptionChanged);
    unawaited(_subscriptions.initialize());
    _goalController.addListener(_handleGoalChanged);
  }

  /// 目标输入变化时刷新开始按钮，不修改控制器中的活动计时。
  void _handleGoalChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  /// 使用当前目标和所选分钟数开始专注，并在失败时给出可读提示。
  Future<void> _startFocus() async {
    final bool started = await widget.controller.startFocus(
      goal: _goalController.text,
      duration: Duration(minutes: _selectedMinutes),
      startImmediately: false,
    );
    if (!mounted) {
      return;
    }
    if (!started) {
      _showMessage('请填写目标，并选择 1 到 180 分钟。');
      return;
    }
    await handleDoNotDisturbAfterFocusStart(context, widget.controller);
    if (!mounted) {
      return;
    }
    FocusScope.of(context).unfocus();
    final bool? openVideo = await showAppGlassDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AppGlassAlertDialog(
        title: '专注任务已创建',
        content: '请打开一个视频关联本次专注任务',
        scrollable: true,
        actions: <Widget>[
          TextButton(
            // 稍后打开函数保留等待关联的首页 Pin。
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('稍后'),
          ),
          FilledButton.icon(
            // 打开视频函数关闭说明并进入用户主动搜索页。
            onPressed: () => Navigator.of(dialogContext).pop(true),
            icon: const Icon(Icons.ondemand_video_rounded),
            label: const Text('打开视频'),
          ),
        ],
      ),
    );
    if (openVideo == true && mounted) {
      widget.onOpenVideo();
    }
  }

  /// 弹出自定义分钟输入框，只接受 1 到 180 的整数。
  Future<void> _selectCustomDuration() async {
    final int? result = await showCustomFocusDurationDialog(
      context,
      initialMinutes: _selectedMinutes,
    );
    if (result != null && mounted) {
      setState(() => _selectedMinutes = result);
    }
  }

  /// 询问用户是否提前结束，确认后由控制器保存实际专注时长。
  Future<void> _confirmEndFocus() async {
    final String? reason = await showFocusTerminationReasonDialog(context);
    if (reason != null) {
      await widget.controller.endFocusEarly(reason: reason);
    }
  }

  /// 手动暂停前显示鼓励，并在用户坚持时记录原因与可选提醒。
  Future<void> _pauseWithEncouragement() async {
    await showFocusInterruptionFlow(
      context,
      controller: widget.controller,
      kind: FocusInterruptionKind.manualPause,
    );
  }

  /// 继续按钮打开关联视频；未关联时进入视频搜索等待用户确认关联。
  void _continueFocus(FocusSession session) {
    if (session.hasVideoAssociation && widget.onOpenLinkedVideo != null) {
      widget.onOpenLinkedVideo!(session);
      return;
    }
    _showMessage('请先打开一个视频并确认关联，播放后计时会自动继续。');
    widget.onOpenVideo();
  }

  /// 根据暂停业务原因返回首页 Pin 中的明确状态文字。
  String _activeStatusLabel(FocusSession session) {
    if (session.status == FocusSessionStatus.running) {
      return '正在专注';
    }
    return switch (session.pauseReason) {
      FocusPauseReason.awaitingVideo => '等待关联视频',
      FocusPauseReason.playback => '等待视频播放',
      FocusPauseReason.interruption => '专注被打断',
      FocusPauseReason.manual => '已暂停',
      null => '已暂停',
    };
  }

  /// 给当前专注延长五分钟，超过三小时上限时显示可读提示。
  Future<void> _extendFocus() async {
    final bool extended = await widget.controller.extendFocus(
      const Duration(minutes: 5), // token-allow: 业务产品时长，每次续时固定 5 分钟
    );
    if (mounted && !extended) {
      _showMessage('计划总时长最多为 180 分钟。');
    }
  }

  /// 在首页底部显示一次短提示，避免操作失败时静默无反馈。
  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// 把倒计时格式化为“分:秒”或“时:分:秒”。
  String _formatCountdown(Duration duration) {
    final int totalSeconds = ((duration.inMilliseconds + 999) ~/ 1000).clamp(
      0,
      24 * 60 * 60,
    );
    final int hours = totalSeconds ~/ 3600;
    final int minutes = (totalSeconds % 3600) ~/ 60;
    final int seconds = totalSeconds % 60;
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  /// 把首页 Pin 保存的视频位置格式化为“视频时间点 12:34”一类的可读文字。
  String _formatVideoPosition(Duration duration) {
    final int totalSeconds = duration.inSeconds.clamp(0, 24 * 60 * 60);
    final int hours = totalSeconds ~/ 3600;
    final int minutes = (totalSeconds % 3600) ~/ 60;
    final int seconds = totalSeconds % 60;
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  /// 把历史时间转换为紧凑的月日与时分，避免列表堆叠完整时间戳。
  String _formatRecordedAt(DateTime? value) {
    if (value == null) {
      return '--';
    }
    final DateTime local = value.toLocal();
    return '${local.month}月${local.day}日 '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  /// 汇总本周（周一起）已记录的专注次数与累计时长，供计时卡底部轻量展示。
  String _weekFocusSummary() {
    final DateTime now = DateTime.now();
    final DateTime weekStart = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    int count = 0;
    Duration total = Duration.zero;
    for (final FocusSession session in widget.controller.history) {
      final DateTime? finished = session.finishedAt?.toLocal();
      if (finished == null || finished.isBefore(weekStart)) {
        continue;
      }
      count += 1;
      total += session.accumulatedFocusDuration;
    }
    final int hours = total.inHours;
    final String durationText = hours > 0
        ? '$hours 小时 ${total.inMinutes % 60} 分'
        : '${total.inMinutes} 分';
    return '本周已专注 $count 次 · 累计 $durationText';
  }

  /// 创建目标输入、时长快捷选项和开始按钮组成的空闲卡片。
  Widget _buildReadyCard(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool canStart = _goalController.text.trim().isNotEmpty;
    final bool customSelected = !_presetMinutes.contains(_selectedMinutes);
    return Card(
      key: const Key('focus-ready-card'),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('准备专注', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text('先写下这段时间唯一要完成的事。', style: theme.textTheme.bodyMedium),
            const SizedBox(height: 18),
            TextField(
              key: const Key('focus-goal-field'),
              controller: _goalController,
              maxLength: FocusTimerController.maximumGoalCharacters,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: '专注目标',
                hintText: '例如：看完高数第三章',
                prefixIcon: Icon(Icons.flag_outlined),
              ),
            ),
            const SizedBox(height: 8),
            Text('计划时长', style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                ..._presetMinutes.map(
                  (int minutes) => ChoiceChip(
                    key: Key('focus-duration-$minutes'),
                    label: Text('$minutes 分钟'),
                    selected: _selectedMinutes == minutes,
                    // 预设时长选择函数只更新表单，不会自动开始计时。
                    onSelected: (_) =>
                        setState(() => _selectedMinutes = minutes),
                  ),
                ),
                ChoiceChip(
                  key: const Key('focus-duration-custom'),
                  label: Text(customSelected ? '$_selectedMinutes 分钟' : '自定义'),
                  selected: customSelected,
                  // 自定义时长函数打开分钟输入弹窗。
                  onSelected: (_) => unawaited(_selectCustomDuration()),
                ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const Key('start-focus-button'),
              // 开始按钮函数验证表单后创建应用级专注记录。
              onPressed: canStart ? () => unawaited(_startFocus()) : null,
              icon: const Icon(Icons.timer_rounded),
              label: const Text('开始专注'),
            ),
            const SizedBox(height: 6),
            TextButton.icon(
              key: const Key('open-video-without-focus'),
              // 直接打开函数允许用户暂时不计时，仍保持首页没有推荐流的主动入口。
              onPressed: widget.onOpenVideo,
              icon: const Icon(Icons.search_rounded),
              label: const Text('打开视频'),
            ),
          ],
        ),
      ),
    );
  }

  /// 创建进行中或暂停中的大号倒计时、进度条和控制按钮。
  Widget _buildActiveCard(BuildContext context, FocusSession session) {
    final ThemeData theme = Theme.of(context);
    final bool paused = session.status == FocusSessionStatus.paused;
    final String statusLabel = _activeStatusLabel(session);
    return Card(
      key: const Key('active-focus-card'),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  paused ? Icons.pause_circle_outline : Icons.adjust_rounded,
                  color: paused
                      ? theme.colorScheme.tertiary
                      : context.tokens.colors.success,
                ),
                const SizedBox(width: 8),
                Text(statusLabel),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              session.goal,
              key: const Key('active-focus-goal'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            // 一屏一环：计时数字居中放在品牌静谧蓝环内，等宽数字稳定阅读。
            Center(
              child: SizedBox.square(
                dimension: 208,
                child: CustomPaint(
                  painter: _FocusRingPainter(
                    progress: widget.controller.progress,
                    color: theme.colorScheme.primary,
                    trackColor: AppTheme.sunkenOf(context),
                  ),
                  child: Center(
                    child: Text(
                      _formatCountdown(widget.controller.remainingDuration),
                      key: const Key('focus-countdown'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displayMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              session.completeOnPartEnd
                  ? '等待当前分P完播 · 目标 ${session.plannedDuration.inMinutes} 分钟'
                  : '剩余 · 目标 ${session.plannedDuration.inMinutes} 分钟',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (session.latestInterruptionReason != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                '上次打断：${session.latestInterruptionReason}',
                key: const Key('focus-last-interruption-reason'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.tertiary,
                ),
              ),
            ],
            if (session.hasVideoAssociation) ...<Widget>[
              const SizedBox(height: 14),
              InkWell(
                key: const Key('focus-linked-video-pin'),
                borderRadius: context.tokens.radii.panelSmall,
                // Pin 点击函数直接恢复关联视频与最后播放位置。
                onTap: widget.onOpenLinkedVideo == null
                    ? null
                    : () => widget.onOpenLinkedVideo!(session),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        session.sourceVideoTitle ?? '关联视频',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      Text(
                        'P${session.sourcePartPageNumber ?? 1} '
                        '${session.sourcePartTitle ?? ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      const Text('上次看到'),
                      Text(
                        '视频时间点 ${_formatVideoPosition(session.sourcePosition)}',
                        key: const Key('focus-last-seen-position'),
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      if (session.sourceFramePath != null &&
                          File(session.sourceFramePath!).existsSync())
                        ClipRRect(
                          borderRadius: context.tokens.radii.chip,
                          child: AspectRatio(
                            aspectRatio: 16 / 9,
                            child: Image.file(
                              File(session.sourceFramePath!),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => ColoredBox(
                                color: context.tokens.colors.scrim,
                                child: const Center(
                                  child: Icon(Icons.broken_image_outlined),
                                ),
                              ),
                            ),
                          ),
                        )
                      else
                        AspectRatio(
                          aspectRatio: 16 / 9,
                          child: ColoredBox(
                            color: context.tokens.colors.scrim,
                            child: const Center(
                              child: Icon(Icons.ondemand_video_rounded),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: <Widget>[
                Expanded(
                  child: FilledButton.icon(
                    key: Key(
                      paused ? 'resume-focus-button' : 'pause-focus-button',
                    ),
                    // 暂停或继续函数由当前状态选择唯一合法的控制器操作。
                    onPressed: () => paused
                        ? _continueFocus(session)
                        : unawaited(_pauseWithEncouragement()),
                    icon: Icon(
                      paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    ),
                    label: Text(paused ? '继续' : '暂停'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('end-focus-button'),
                    // 结束函数先弹出确认，避免误触丢失正在进行的状态。
                    onPressed: () => unawaited(_confirmEndFocus()),
                    icon: const Icon(Icons.stop_rounded),
                    label: const Text('结束'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const Key('extend-focus-button'),
              // 续时按钮函数在允许范围内给当前专注增加五分钟。
              onPressed: () => unawaited(_extendFocus()),
              icon: const Icon(Icons.more_time_rounded),
              label: const Text('+5 分钟'),
            ),
            const SizedBox(height: 12),
            Text(
              _weekFocusSummary(),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 创建最近一次完成或提前结束的结果提示卡片。
  Widget _buildFinishedCard(BuildContext context, FocusSession session) {
    final bool completed = session.status == FocusSessionStatus.completed;
    return Card(
      key: const Key('focus-finished-card'),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(18, 10, 8, 10),
        leading: CircleAvatar(
          child: Icon(completed ? Icons.check_rounded : Icons.stop_rounded),
        ),
        title: Text(completed ? '专注完成' : '已提前结束'),
        subtitle: Text(
          '${session.goal}\n实际专注 ${session.accumulatedFocusDuration.inMinutes} 分钟',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: IconButton(
          // 关闭结果函数仅隐藏提示，历史记录仍保存在本机。
          onPressed: widget.controller.dismissLastFinishedSession,
          icon: const Icon(Icons.close_rounded),
          tooltip: '关闭',
        ),
      ),
    );
  }

  /// 创建今日专注分钟和正常完成次数的轻量汇总卡片。
  Widget _buildTodaySummary(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      key: const Key('focus-today-summary'),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: <Widget>[
            Expanded(
              child: _FocusMetric(
                label: '今日专注',
                value: '${widget.controller.todayFocusedDuration().inMinutes}',
                unit: '分钟',
              ),
            ),
            SizedBox(
              height: 46,
              child: VerticalDivider(color: theme.colorScheme.outlineVariant),
            ),
            Expanded(
              child: _FocusMetric(
                label: '按时完成',
                value: '${widget.controller.todayCompletedCount()}',
                unit: '次',
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 创建最多五条最近专注记录，空历史时显示本机保存说明。
  Widget _buildRecentHistory(BuildContext context) {
    final List<FocusSession> recent = widget.controller.history
        .take(5)
        .toList(growable: false);
    return Card(
      key: const Key('focus-recent-history'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
              child: Text(
                '最近记录',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            if (recent.isEmpty)
              const Padding(
                padding: EdgeInsets.fromLTRB(18, 4, 18, 14),
                child: Text('完成或结束一次专注后，记录会保存在当前设备。'),
              )
            else
              ...recent.map(
                (FocusSession session) => ListTile(
                  leading: Icon(
                    session.status == FocusSessionStatus.completed
                        ? Icons.check_circle_outline_rounded
                        : Icons.timelapse_rounded,
                  ),
                  title: Text(
                    session.goal,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${_formatRecordedAt(session.finishedAt)} · '
                    '${session.accumulatedFocusDuration.inMinutes} 分钟',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 创建专注台完整滚动页面，并随控制器每秒更新活动倒计时和统计。
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (BuildContext context, Widget? child) {
        final FocusSession? activeSession = widget.controller.activeSession;
        final FocusSession? finishedSession =
            widget.controller.lastFinishedSession;
        // 首页只呈现品牌、问候、日期、订阅入口和两个主操作，内容不随滚动展开。
        if (widget.onOpenProfile != null) {
          return _buildHomeScreen(context);
        }
        final double floatingBarInset = FloatingBottomBarInset.of(context);
        // 独立专注页的 AppBar 由外层 FocusPage 提供，与“我的”页保持一致；
        // 这里只负责页面内容，避免重复的页头骨架。
        final Widget scrollView = CustomScrollView(
          controller: _scrollController,
          // 顶部下拉到极限后继续下拉要能手势返回首页；滚动视图会赢下手势竞争，
          // 所以不能用外层 GestureDetector，改在这里监听 overscroll。
          physics: widget.onPullDownToDismiss == null
              ? null
              : const AlwaysScrollableScrollPhysics(),
          slivers: <Widget>[
            _buildCardsSliver(context, activeSession, finishedSession),
            if (floatingBarInset > 0)
              SliverPadding(padding: EdgeInsets.only(bottom: floatingBarInset)),
          ],
        );
        final Widget content = widget.onPullDownToDismiss == null
            ? scrollView
            : NotificationListener<ScrollNotification>(
                onNotification: _handlePullDownNotification,
                child: scrollView,
              );
        if (floatingBarInset <= 0) {
          return content;
        }
        // 把底部留白放进滚动视图内部：Padding 包在外面会让滚动视图的绘制边界
        // 整体上移，玻璃底栏下方只剩 Scaffold 底色，形成整条暗带；这里改成
        // CustomScrollView 的最后一个 sliver 的 padding，让视图铺满到玻璃下方。
        return content;
      },
    );
  }

  /// 监听列表在顶部的继续下拉；累计超过阈值即返回首页。
  ///
  /// 只在"起手时已在顶部"的情况下累计位移，避免用户从中间往下滚时误触发。
  bool _handlePullDownNotification(ScrollNotification notification) {
    if (widget.onPullDownToDismiss == null) return false;
    if (notification is ScrollStartNotification) {
      final metrics = notification.metrics;
      _pullDownArmed = metrics.pixels <= metrics.minScrollExtent + 0.5;
      _pullDownExtent = 0;
    } else if (notification is OverscrollNotification) {
      if (_pullDownArmed && notification.overscroll < 0) {
        _pullDownExtent += -notification.overscroll;
        if (_pullDownExtent > 96) {
          _pullDownExtent = 0;
          _pullDownArmed = false;
          widget.onPullDownToDismiss!.call();
        }
      }
    } else if (notification is ScrollEndNotification) {
      _pullDownArmed = false;
      _pullDownExtent = 0;
    }
    return false;
  }

  /// 释放目标输入控制器，离开应用后不再保留文本监听。
  @override
  void dispose() {
    _subscriptions.removeListener(_subscriptionChanged);
    _goalController
      ..removeListener(_handleGoalChanged)
      ..dispose();
    _scrollController.dispose();
    super.dispose();
  }
}

/// 在今日汇总卡中显示一个带单位的专注指标。
class _FocusMetric extends StatelessWidget {
  /// 创建单项指标文字，数值保持突出但不引入排行榜压力。
  const _FocusMetric({
    required this.label,
    required this.value,
    required this.unit,
  });

  final String label;
  final String value;
  final String unit;

  /// 创建指标标题、数值和单位的垂直布局。
  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      children: <Widget>[
        Text(label, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 4),
        Text.rich(
          TextSpan(
            children: <InlineSpan>[
              TextSpan(
                text: value,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              TextSpan(text: ' $unit'),
            ],
          ),
        ),
      ],
    );
  }
}

/// 绘制专注计时环：中性底环上用品牌静谧蓝描出已完成进度。
class _FocusRingPainter extends CustomPainter {
  /// 创建计时环画笔，进度取值 0 到 1。
  const _FocusRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  /// 已完成的专注进度比例。
  final double progress;

  /// 进度环颜色，使用主题强调色。
  final Color color;

  /// 未完成底环颜色，使用中性凹槽色。
  final Color trackColor;

  /// 先画完整底环，再从顶部顺时针描出进度弧。
  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    final double radius = size.shortestSide / 2 - 9;
    final Rect arcRect = Rect.fromCircle(center: center, radius: radius);
    final Paint track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..color = trackColor;
    canvas.drawCircle(center, radius, track);
    final Paint arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(
      arcRect,
      -math.pi / 2,
      2 * math.pi * progress.clamp(0, 1),
      false,
      arc,
    );
  }

  /// 进度、颜色变化时重绘。
  @override
  bool shouldRepaint(_FocusRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor;
}
