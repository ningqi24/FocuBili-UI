import '../../services/cache_lifecycle.dart';
import '../learning/learning_add_sheet.dart';
import 'dart:async';

import 'package:focubili/features/common/app_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';
import 'widgets/player_tap_gesture.dart';

import '../../core/layout/adaptive_layout.dart';
import '../../core/widgets/drag_checkbox_options.dart';
import '../../core/widgets/drag_selection_region.dart';
import '../../core/layout/app_scroll_behavior.dart';
import '../../core/layout/device_orientation_policy.dart';
import '../../core/theme/app_theme.dart';
import '../../features/common/video_batch_actions.dart';
import '../../features/common/watch_history_badge.dart';
import '../../features/focus/focus_timer_controller.dart';
import '../../features/focus/focus_timer_scope.dart';
import '../../features/focus/focus_interruption_dialog.dart';
import '../../features/focus/player_focus_sheet.dart';
import '../../features/focus/player_focus_onboarding.dart';
import '../../features/notes/video_note_composer.dart';
import '../../features/profile/user_profile_page.dart';
import '../../models/playback_queue.dart';
import '../../models/video_note.dart';
import '../../platform/app_platform.dart';
import '../../models/video_preview.dart';
import '../../models/app_favorite.dart';
import '../../models/player_enhancement.dart';
import '../../models/video_shot_preview.dart';
import '../../models/public_profile.dart';
import '../../models/watch_history_entry.dart';
import '../../models/learning_list_entry.dart';
import '../../models/offline_download_task.dart';
import '../../models/playback_mode.dart';
import '../../models/ab_repeat_range.dart';
import '../profile/content_blocklist_page.dart';
import '../search/content_block_actions.dart';
import '../../services/device_status_service.dart';
import '../../services/external_link_service.dart';
import '../../services/native_playback_service.dart';
import '../../services/playback_service_factory.dart';
import '../../services/playback_video_surface.dart';
import '../../services/player_overlay_service.dart';
import '../../services/subtitle_diagnostic_log.dart';
import '../../services/player_overlay_service_factory.dart';
import '../../services/problem_diagnostics_service.dart';
import '../../services/bilibili_public_content_service.dart';
import '../../services/bilibili_interaction_service.dart';
import '../../services/bilibili_service.dart';
import '../../services/video_tag_preferences.dart';
import '../../services/watch_history_service.dart';
import '../../services/learning_list_service.dart';
import '../../services/offline_video_service.dart';
import '../../services/offline_download_queue.dart';
import '../../services/download_notification_service.dart';
import '../../services/playback_source_resolver.dart';
import '../../services/local_file_playback_service.dart';
import '../../services/listening_playback_service.dart';
import '../../services/windows_experience_service.dart';
import '../../services/player_route_session.dart';
import '../profile/offline_videos_page.dart';
import '../../services/app_favorites_service.dart';
import '../../services/video_shot_service.dart';
import '../../services/video_note_service.dart';
import '../../models/player_overlay_data.dart';
import '../../models/danmaku_preferences.dart';
import '../../models/danmaku_launch_scheduler.dart';
import '../../models/danmaku_presentation_window.dart';
import '../../models/danmaku_timeline_index.dart';
import '../../models/focus_session.dart';
import '../../models/playback_preferences.dart';
import '../../services/danmaku_preferences_service.dart';
import '../../services/playback_preferences_service.dart';
import '../../services/bilibili_player_enhancement_service.dart';
import 'enhancements/interactive_video_overlay.dart';
import 'enhancements/playback_completion_overlay.dart';
import 'enhancements/player_enhancement_controller.dart';
import 'enhancements/video_chapter_widgets.dart';
import '../../core/theme/app_text_scale.dart';
import 'playback_resume_plan.dart';
import 'widgets/player_ab_repeat_dock.dart';
import 'widgets/player_ab_repeat_sheet.dart';
import 'widgets/player_control_widgets.dart';
import 'widgets/player_control_layout.dart';
import 'widgets/player_library_action.dart';
import 'widgets/player_note_tile.dart';
import 'widgets/fullscreen_video_transform.dart';
import 'widgets/player_timeline.dart';
import 'widgets/player_subtitle_sheet.dart';
import 'widgets/player_action_feedback.dart';
import 'widgets/player_feedback_layout.dart';
import 'widgets/player_notice_controller.dart';
import '../../theme/palettes/player.dart';
import '../../core/ui/ui.dart';

part 'player_collection_sheet.dart';
part 'player_layout_widgets.dart';
part 'player_danmaku_rendering.dart';
part 'player_playback_session.dart';
part 'player_learning_coordinator.dart';
part 'player_focus_coordinator.dart';
part 'player_gesture_coordinator.dart';
part 'player_notes_workspace.dart';
part 'player_note_flags_coordinator.dart';
part 'player_timeline_view.dart';
part 'player_viewport_coordinator.dart';
part 'player_overlay_coordinator.dart';
part 'player_controls_coordinator.dart';
part 'player_listening_coordinator.dart';
part 'player_sleep_timer_coordinator.dart';
part 'player_video_coordinator.dart';
part 'player_multi_part_cache.dart';
part 'player_playlist_coordinator.dart';
part 'player_ab_repeat_coordinator.dart';
part 'player_controls_view.dart';
part 'player_feedback_view.dart';
part 'player_details_view.dart';
part 'player_video_tags.dart';
part 'player_local_library.dart';
part 'player_desktop_pointer.dart';
part 'player_tools_panel.dart';
part 'player_collection_view.dart';
part 'player_page_view.dart';

/// 标识播放器画面应保留比例、裁切填充，还是按容器比例拉伸。
enum _VideoFitMode { contain, cover, stretch }

/// 标识播放器右上角“更多”菜单中可执行的本地播放器设置。

/// 标识合集展开列表的四种本地排序方式，不改变服务端原始合集顺序。
enum _CollectionEntryOrder { original, newest, oldest, mostPlayed }

/// 标识播放器首次跳转来自笔记还是专注记录，以显示准确提示文案。
enum PlayerInitialPositionSource { note, focus, learning, externalLink }

/// 新架构的原生播放器页面，提供简洁的 App 风格控制层。
class PlayerPage extends StatefulWidget {
  /// 创建播放器页面，并允许测试替换原生播放和本地观看记录服务。
  const PlayerPage({
    super.key,
    required this.video,
    this.playbackService,
    this.watchHistoryService,
    this.learningListService,
    this.deviceStatusService,
    this.playerOverlayService,
    this.bilibiliService,
    this.publicContentService,
    this.interactionService,
    this.videoShotService,
    this.videoNoteService,
    this.danmakuPreferencesService,
    this.playbackPreferencesService,
    this.playerEnhancementService,
    this.offlineVideoService,
    this.downloadQueue,
    this.forceOffline = false,
    this.appFavoritesService,
    this.focusTimerController,
    this.externalLinkLauncher,
    this.appPlatform,
    this.initialPartCid,
    this.initialPosition,
    this.initialPositionSource = PlayerInitialPositionSource.note,
    this.playbackQueue,
  });

  final VideoPreview video;

  /// 显式来源列表；为空时播放器只使用视频自带的合集信息。
  final PlaybackQueue? playbackQueue;
  final PlaybackService? playbackService;
  final WatchHistoryService? watchHistoryService;
  final LearningListService? learningListService;
  final DeviceStatusService? deviceStatusService;
  final PlayerOverlayService? playerOverlayService;
  final BilibiliService? bilibiliService;
  final BilibiliPublicContentService? publicContentService;
  final BilibiliInteractionService? interactionService;
  final VideoShotService? videoShotService;
  final VideoNoteService? videoNoteService;
  final DanmakuPreferencesService? danmakuPreferencesService;
  final PlaybackPreferencesService? playbackPreferencesService;
  final BilibiliPlayerEnhancementService? playerEnhancementService;
  final OfflineVideoService? offlineVideoService;
  final OfflineDownloadQueue? downloadQueue;
  final bool forceOffline;
  final AppFavoritesService? appFavoritesService;
  final FocusTimerController? focusTimerController;
  final ExternalLinkLauncher? externalLinkLauncher;
  final AppPlatform? appPlatform;
  final int? initialPartCid;
  final Duration? initialPosition;
  final PlayerInitialPositionSource initialPositionSource;

  /// 创建播放器状态，保存播放、进度、控制层和全屏状态。
  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

/// 管理原生视频纹理、播放状态、手势、控制层和系统全屏状态。
class _PlayerPageState extends State<PlayerPage>
    with
        SingleTickerProviderStateMixin,
        WidgetsBindingObserver,
        _PlayerPlaybackSession,
        _PlayerLearningCoordinator,
        _PlayerFocusCoordinator,
        _PlayerGestureCoordinator,
        _PlayerNotesWorkspace,
        _PlayerNoteFlagsCoordinator,
        _PlayerViewportCoordinator,
        _PlayerOverlayCoordinator,
        _PlayerListeningCoordinator,
        _PlayerSleepTimerCoordinator,
        _PlayerAbRepeatCoordinator,
        _PlayerControlsCoordinator,
        _PlayerVideoCoordinator,
        _PlayerPlaylistCoordinator,
        _PlayerDesktopPointer {
  /// 已打开的工具面板会话；为空表示未打开。
  _PlayerToolsSession? _playerToolsSession;
  final FocusNode _playerToolsTriggerFocus = FocusNode(
    debugLabel: 'player-tools-trigger',
  );

  /// 播放器主键盘焦点；工具面板关闭后把焦点交回这里，
  /// 否则焦点会停在工具按钮上，空格键被按钮吞掉（桌面端无法用空格暂停）。
  final FocusNode playerKeyboardFocus = FocusNode(
    debugLabel: 'player-keyboard',
  );
  bool get _playerToolsOpen => _playerToolsSession != null;

  @override
  late final PlaybackService _playbackService;
  @override
  late final WatchHistoryService _watchHistoryService;
  @override
  late final LearningListService _learningListService;

  /// 合集预览与完整面板共享的学习清单标记（按 BV 号）。
  @override
  final _collectionLearningMembership = ValueNotifier<Set<String>>({});
  @override
  bool _collectionLearningAddBusy = false;

  /// 每次切离合集来源都递增，使此前打开的保存入口失效。
  @override
  int _collectionSessionGeneration = 0;

  /// 用稳定身份识别同一合集，两个空来源也视为相同。
  @override
  bool _sameCollection(VideoCollection? first, VideoCollection? second) =>
      first?.id == second?.id &&
      first?.ownerMid == second?.ownerMid &&
      first?.title == second?.title;
  @override
  late final DeviceStatusService _deviceStatusService;
  @override
  late final AppPlatform _appPlatform;
  @override
  late final BilibiliService _bilibiliService;
  final PlayerTagSession _tagSession = PlayerTagSession();
  @override
  late final BilibiliPublicContentService _publicContentService;
  late final BilibiliInteractionService _interactionService;
  @override
  late final VideoShotService _videoShotService;
  @override
  late final VideoNoteService _videoNoteService;
  @override
  late final ProblemDiagnosticsService _problemDiagnosticsService;
  @override
  late VideoPreview _activeVideo;

  /// 视频切换后把新视频绑定到标签会话，标签按需重新加载。
  @override
  void _onActiveVideoChanged(VideoPreview video) => _tagSession.bind(video);

  @override
  late VideoPart _currentPart;
  BilibiliInteractionState _interactionState = const BilibiliInteractionState();
  bool _interactionLoading = false;
  String? _interactionAction;
  final Map<int, bool> _authorFollowingStates = <int, bool>{};
  final Set<int> _authorFollowActions = <int>{};
  int _likeCountDelta = 0;
  int _coinCountDelta = 0;
  int _favoriteCountDelta = 0;
  @override
  /// 合集卡片与展开面板共用的 B 站订阅状态。
  final ValueNotifier<_CollectionSubscription> _collectionSubscription =
      ValueNotifier<_CollectionSubscription>((
        seasonId: null,
        subscribed: false,
        known: false,
        loading: false,
        busy: false,
        notice: null,
      ));
  int _collectionSubscriptionGeneration = 0;

  @override
  final List<VideoPreview> _collectionVideoBackStack = <VideoPreview>[];
  @override
  final ScrollController _partScrollController = ScrollController();
  @override
  final ScrollController _collectionPreviewScrollController =
      ScrollController();
  final Map<String, TapGestureRecognizer> _descriptionMentionRecognizers =
      <String, TapGestureRecognizer>{};
  final Map<String, TapGestureRecognizer> _descriptionLinkRecognizers =
      <String, TapGestureRecognizer>{};
  @override
  bool _showControls = true;

  /// 清理上一支视频的互动状态，并开始读取新视频对应的账号状态。
  @override
  void _resetVideoInteractionState() {
    _interactionState = const BilibiliInteractionState();
    _interactionAction = null;
    _authorFollowingStates.clear();
    _authorFollowActions.clear();
    _likeCountDelta = 0;
    _coinCountDelta = 0;
    _favoriteCountDelta = 0;
    _currentVideoDownloaded = false;
    _appFavoriteFolderIds = const <String>{};
  }

  /// 在视频切换完成后异步读取当前视频的互动状态，避开 setState 回调中的异步副作用。
  @override
  void _startVideoInteractionStateLoad() {
    unawaited(_loadVideoInteractionState());
    unawaited(_loadOfflineState());
    unawaited(_loadAppFavoriteState());
    // 合集订阅状态与互动状态一起随视频切换刷新。
    unawaited(_loadCollectionSubscription());
  }

  /// 读取当前合集的 B 站订阅状态；账号未登录或只读时保持未知。
  Future<void> _loadCollectionSubscription({
    bool force = false,
    bool surfaceError = false,
  }) async {
    final int? seasonId = _activeVideo.collection?.id;
    final _CollectionSubscription previous = _collectionSubscription.value;
    final bool resetState = previous.seasonId != seasonId;
    if (!resetState && (previous.loading || (previous.busy && !force))) {
      return;
    }
    final bool shouldLoad =
        seasonId != null &&
        seasonId > 0 &&
        (force ||
            widget.interactionService != null ||
            CacheLifecycle.accountScope != 'guest');
    final int generation = ++_collectionSubscriptionGeneration;
    bool subscribed = !resetState && previous.subscribed;
    bool known = !resetState && previous.known;
    String? notice = resetState || surfaceError ? null : previous.notice;
    _collectionSubscription.value = (
      seasonId: seasonId,
      subscribed: subscribed,
      known: known,
      loading: shouldLoad,
      busy: false,
      notice: notice,
    );
    if (!shouldLoad) return;
    final int activeSeasonId = seasonId;
    try {
      subscribed = await _interactionService.loadCollectionSubscribedState(
        activeSeasonId,
      );
      known = true;
      if (surfaceError) notice = '订阅状态已同步，请再次点击操作';
    } on Object catch (error) {
      known = false;
      if (surfaceError) notice = error.toString();
    }
    if (_isCurrentCollectionSubscription(seasonId, generation)) {
      _collectionSubscription.value = (
        seasonId: seasonId,
        subscribed: subscribed,
        known: known,
        loading: false,
        busy: false,
        notice: notice,
      );
      if (surfaceError && notice != null) _showTransientSnackBar(notice);
    }
  }

  /// 判断异步订阅读写结果是否仍属于播放器当前账号与合集。
  bool _isCurrentCollectionSubscription(int? seasonId, int generation) =>
      mounted &&
      _activeVideo.collection?.id == seasonId &&
      _collectionSubscriptionGeneration == generation;

  /// 状态未知时先校验写权限并重查，状态已确认时才提交订阅变更。
  @override
  Future<bool> _toggleActiveCollectionSubscription(
    VideoCollection collection,
  ) async {
    final int seasonId = collection.id;
    final _CollectionSubscription state = _collectionSubscription.value;
    if (state.loading ||
        state.busy ||
        seasonId <= 0 ||
        state.seasonId != seasonId ||
        _activeVideo.collection?.id != seasonId) {
      return state.subscribed;
    }
    final int generation = ++_collectionSubscriptionGeneration;
    _collectionSubscription.value = (
      seasonId: seasonId,
      subscribed: state.subscribed,
      known: state.known,
      loading: false,
      busy: true,
      notice: null,
    );
    bool subscribed = state.subscribed;
    String notice;
    try {
      if (!state.known) {
        await _interactionService.ensureAccountWritable();
        if (_isCurrentCollectionSubscription(seasonId, generation)) {
          await _loadCollectionSubscription(surfaceError: true, force: true);
        }
        return mounted && _collectionSubscription.value.subscribed;
      }
      await _interactionService.setCollectionSubscribed(
        seasonId: seasonId,
        subscribe: !state.subscribed,
      );
      subscribed = !state.subscribed;
      notice = subscribed ? '已订阅合集，并同步到 B 站' : '已取消 B 站合集订阅';
    } on Object catch (error) {
      notice = error.toString();
    }
    if (_isCurrentCollectionSubscription(seasonId, generation)) {
      _collectionSubscription.value = (
        seasonId: seasonId,
        subscribed: subscribed,
        known: state.known,
        loading: false,
        busy: false,
        notice: notice,
      );
      _showTransientSnackBar(notice);
    }
    return mounted && _collectionSubscription.value.subscribed;
  }

  /// 为播放器各个视图扩展提供统一的状态更新入口，避免扩展直接访问 State 的保护成员。
  /// Refreshes local per-part membership without requesting online interaction data.
  @override
  void _refreshOfflinePartState() {
    _updatePlayerState(() => _currentVideoDownloaded = false);
    unawaited(_loadOfflineState());
  }

  /// Applies view-owned state changes only while mounted.
  void _updatePlayerState(VoidCallback update) {
    if (mounted) {
      setState(update);
    }
  }

  @override
  bool _isDraggingProgress = false;
  @override
  double _progress = 0;
  @override
  Timer? _controlsTimer;
  @override
  Timer? _interactivePromptTimer;
  @override
  final PlayerNoticeController _playerNotices = PlayerNoticeController();
  @override
  Timer? _playerStatusTimer;
  @override
  Timer? _sleepTimer;
  @override
  double _playbackSpeed = 1;
  @override
  bool _playbackLoopEnabled = false;
  @override
  DateTime? _sleepTimerDeadline;
  @override
  int? _pauseAfterPlayCount;
  @override
  int _completedPlayCount = 0;
  @override
  bool _loopRestartInFlight = false;
  @override
  bool _partSelectorExpanded = false;
  @override
  bool _partsAscending = true;
  @override
  _VideoFitMode _videoFitMode = _VideoFitMode.contain;
  @override
  bool _descriptionExpanded = false;
  @override
  String? _openingCollectionBvid;
  @override
  bool _interactiveChoiceOpening = false;
  @override
  DateTime _playerClock = DateTime.now();
  @override
  int? _batteryPercent;
  @override
  DeviceNetworkType _networkType = DeviceNetworkType.other;
  @override
  bool _playerStatusSyncScheduled = false;
  @override
  bool _pendingPlayerStatusVisible = false;
  @override
  String? _locatedCollectionPreviewBvid;
  @override
  late final PlaybackPreferencesService _playbackPreferencesService;
  @override
  late final PlayerEnhancementController _playerEnhancementController;
  @override
  late final OfflineVideoService _offlineVideoService;
  late final OfflineDownloadQueue _downloadQueue;
  StreamSubscription<dynamic>? _downloadCompletionSubscription;
  late final PlayerRouteSession _routeSession;
  bool _offlineDownloading = false;
  bool _currentVideoDownloaded = false;
  int _offlineStateGeneration = 0;
  late final AppFavoritesService _appFavoritesService;
  Set<String> _appFavoriteFolderIds = const <String>{};
  bool _appFavoriteLoading = false;
  bool _appFavoriteBusy = false;
  @override
  PlaybackPreferences _playbackPreferences = const PlaybackPreferences();

  /// 判断原生播放器是否真的在播放，避免 Flutter 页面自己伪造播放状态。
  @override
  bool get _playing => _playbackSnapshot.isPlaying;

  /// 优先使用原生播放器返回的真实总时长，加载前暂以视频卡片时长保持界面稳定。
  @override
  Duration get _displayDuration {
    return _playbackSnapshot.duration > Duration.zero
        ? _playbackSnapshot.duration
        : _currentPart.duration;
  }

  /// 切换简介的展开状态，供详情视图扩展通过合法的 State 成员刷新界面。
  void _toggleDescriptionExpanded() {
    setState(() {
      _descriptionExpanded = !_descriptionExpanded;
    });
  }

  /// 应用初始续播配置；恢复到其他分 P 时同时撤销旧字幕和弹幕请求。
  @override
  void _applyInitialPlaybackConfiguration({
    required VideoPart part,
    required SystemPlaybackLevels levels,
    required DeviceNetworkType networkType,
    required int preferredQuality,
  }) {
    final partChanged = _currentPart.cid != part.cid;
    if (partChanged) {
      _clearSubtitlesForPart();
      _clearDanmakuForPart();
    }
    setState(() {
      _currentPart = part;
      _brightness = levels.brightness;
      _volume = levels.volume;
      _networkType = networkType;
      _currentQuality = preferredQuality;
      _preferredOpeningQuality = preferredQuality;
      _defaultQualityPending = true;
    });
    if (partChanged) _refreshPlayerNoteIdentity();
  }

  /// 创建播放服务、订阅原生状态，并启动视频纹理和播放数据请求。
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializePlayerOverlayCoordinator(vsync: this);
    CacheLifecycle.subtitles.addListener(_clearSubtitlesForPart);
    _activeVideo = widget.video;
    _currentPart = _activeVideo.initialPart;
    _notePartCid = _currentPart.cid;
    _initializePlaylist();
    _playbackService = widget.playbackService ?? createDefaultPlaybackService();
    _watchHistoryService = widget.watchHistoryService ?? WatchHistoryService();
    _learningListService = widget.learningListService ?? LearningListService();
    _deviceStatusService =
        widget.deviceStatusService ?? const NativeDeviceStatusService();
    _bilibiliService = widget.bilibiliService ?? BilibiliVideoInfoService();
    _tagSession
      ..initialize(_bilibiliService)
      ..bind(_activeVideo);
    _publicContentService =
        widget.publicContentService ?? BilibiliHttpPublicContentService();
    _interactionService =
        widget.interactionService ?? BilibiliInteractionService();
    _videoShotService =
        widget.videoShotService ??
        (widget.playbackService == null
            ? BilibiliVideoShotService()
            : const EmptyVideoShotService());
    _videoNoteService = widget.videoNoteService ?? VideoNoteService();
    _initializePlayerNoteFlags();
    _appPlatform = widget.appPlatform ?? AppPlatformDetector.current;
    _problemDiagnosticsService = ProblemDiagnosticsService();
    _playbackPreferencesService =
        widget.playbackPreferencesService ?? const PlaybackPreferencesService();
    _offlineVideoService = widget.offlineVideoService ?? OfflineVideoService();
    _downloadQueue = widget.downloadQueue ?? OfflineDownloadQueue.instance;
    OfflineVideoService.revision.addListener(_refreshOfflinePartState);
    _downloadCompletionSubscription = _downloadQueue.completions.listen((_) {
      if (mounted) unawaited(_loadOfflineState());
    });
    _routeSession = PlayerRouteSession(
      pause: _pauseForExternalNavigation,
      restore: _restoreFromExternalNavigation,
    )..attach();
    _appFavoritesService = widget.appFavoritesService ?? AppFavoritesService();
    _playerEnhancementController = PlayerEnhancementController(
      service:
          widget.playerEnhancementService ??
          (widget.playbackService == null
              ? BilibiliPublicPlayerEnhancementService()
              : const EmptyPlayerEnhancementService()),
    )..addListener(_handlePlayerEnhancementChanged);
    _startPlayerPlaybackSession(widget.initialPosition);
    unawaited(_loadWatchHistoryBadges());
    unawaited(_loadCurrentLearningListEntry());
    _startVideoInteractionStateLoad();
    unawaited(_loadDanmakuPreferences());
    if (widget.playbackService == null) {
      unawaited(_allowPlayerOrientations());
    }
  }

  /// 绑定应用级专注控制器，使从首页或播放器发起的专注都能触发结束联动。
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bindFocusController(
      widget.focusTimerController ?? FocusTimerScope.maybeOf(context),
    );
    _scheduleOrientationSync();
  }

  /// 设备尺寸或旋转发生变化时，在下一帧根据横竖屏同步播放器全屏状态。
  @override
  void didChangeMetrics() {
    _scheduleOrientationSync();
  }

  /// 返回应用时刷新本机笔记，兼容从外部笔记页面返回后的标记更新。
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _handleAbRepeatLifecycle(state);
    if (state == AppLifecycleState.resumed) {
      unawaited(_loadCurrentVideoNotes());
    }
  }

  /// 读取当前电量；替换了原生播放器却未提供设备服务时直接返回未知，避免调用不存在的平台通道。
  @override
  Future<int?> _loadBatteryPercentSafely() async {
    if (widget.playbackService != null && widget.deviceStatusService == null) {
      return null;
    }
    try {
      return await _deviceStatusService.loadBatteryPercent();
    } catch (_) {
      return null;
    }
  }

  /// 测试或父组件更换注入控制器时，解绑旧实例并监听新实例。
  @override
  void didUpdateWidget(covariant PlayerPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusTimerController != widget.focusTimerController) {
      _bindFocusController(
        widget.focusTimerController ?? FocusTimerScope.maybeOf(context),
      );
    }
  }

  /// 离开页面前取消重试状态、订阅和计时器，释放原生资源并恢复竖屏与系统栏。
  @override
  void dispose() {
    _tagSession.dispose();
    CacheLifecycle.subtitles.removeListener(_clearSubtitlesForPart);
    OfflineVideoService.revision.removeListener(_refreshOfflinePartState);
    unawaited(_downloadCompletionSubscription?.cancel());
    _routeSession.detach();
    WidgetsBinding.instance.removeObserver(this);
    _flushCurrentWatchHistoryProgress();
    _flushCurrentLearningListProgress();
    // AB 复读的定时器与未完成的跳转必须先收口，否则会在页面销毁后回调。
    unawaited(_disposeAbRepeat());
    _disposePlaylist();
    _playerToolsSession?.closeAfterOwnerDisposed();
    _playerToolsTriggerFocus.dispose();
    playerKeyboardFocus.dispose();
    _collectionSubscription.dispose();
    _collectionLearningMembership.dispose();
    _disposeDesktopPointer();
    _disposePlayerControlsCoordinator();
    _disposePlayerVideoCoordinator();
    _disposePlayerPlaybackSession();
    _disposePlayerFocusCoordinator();
    _disposePlayerGestureCoordinator();
    _disposePlayerNotesWorkspace();
    _disposePlayerOverlayCoordinator();
    _disposeDescriptionRecognizers();
    unawaited(_playbackService.dispose());
    unawaited(_restoreSystemUi());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 页面状态变化时同步已打开面板的可用项，但不重建另一个路由。
    _refreshPlayerTools();
    return _buildPlayerPage(context);
  }
}
