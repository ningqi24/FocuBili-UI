part of 'player_page.dart';

/// 封装分 P、互动剧情、章节、合集视频和嵌套播放器之间的导航。
mixin _PlayerVideoCoordinator
    on
        State<PlayerPage>,
        _PlayerPlaybackSession,
        _PlayerLearningCoordinator,
        _PlayerFocusCoordinator,
        _PlayerGestureCoordinator,
        _PlayerNotesWorkspace,
        _PlayerNoteFlagsCoordinator,
        _PlayerViewportCoordinator,
        _PlayerOverlayCoordinator,
        _PlayerControlsCoordinator {
  int _partSwitchGeneration = 0;

  /// 所有切视频、切分 P 与剧情跳转共用代次，新操作撤销仍在等待的旧操作。
  int _beginVideoNavigation() {
    final generation = ++_partSwitchGeneration;
    if (mounted && _interactiveChoiceOpening) {
      setState(() => _interactiveChoiceOpening = false);
    }
    return generation;
  }

  /// 在每个异步边界后同时核对操作代次和原视频，拒绝将旧 CID 写入新 BV。
  bool _isCurrentVideoNavigation(int generation, {String? bvid}) =>
      mounted &&
      generation == _partSwitchGeneration &&
      (bvid == null || bvid == _activeVideo.bvid);

  /// 更新当前正在展示的视频资料。
  set _activeVideo(VideoPreview value);

  /// 视频资料被替换后的回调（例如重新绑定按需加载的标签会话）。
  void _onActiveVideoChanged(VideoPreview video);

  /// 更新当前正在播放的分 P。
  set _currentPart(VideoPart value);

  /// 重置当前视频的互动状态并异步读取新视频的互动状态。
  void _resetVideoInteractionState();

  /// 在视频状态更新完成后启动互动状态读取。
  void _startVideoInteractionStateLoad();

  /// Reloads local offline membership after changing the current CID.
  @override
  void _refreshOfflinePartState();

  /// 响应独立增强控制器变化，刷新章节界面，并处理已完播或即将到结尾的互动选择。
  void _handlePlayerEnhancementChanged() {
    if (!mounted) {
      return;
    }
    final PlaybackSnapshot snapshot = _playbackSnapshot;
    setState(() {
      if (snapshot.phase == PlaybackPhase.ended &&
          !_interactiveChoiceOpening &&
          _playerEnhancementController.handlesPlaybackCompletion) {
        _interactivePromptVisible = true;
        _completionPromptVisible = false;
        _showControls = true;
      }
    });
    _scheduleInteractiveChoicePrompt(snapshot);
  }

  /// 根据真实总时长安排选项计时器，让结尾前的毫秒提前量不会被半秒状态刷新跳过。
  @override
  void _scheduleInteractiveChoicePrompt(PlaybackSnapshot snapshot) {
    _interactivePromptTimer?.cancel();
    _interactivePromptTimer = null;
    if (!mounted ||
        snapshot.phase != PlaybackPhase.ready ||
        !snapshot.isPlaying ||
        snapshot.isInPictureInPicture ||
        _interactivePromptVisible ||
        _interactiveChoiceOpening) {
      return;
    }
    final Duration? delay = _playerEnhancementController.interactiveChoiceDelay(
      position: snapshot.position,
      duration: snapshot.duration,
    );
    if (delay == null) {
      return;
    }
    if (delay <= Duration.zero) {
      unawaited(_presentInteractiveChoice(snapshot));
      return;
    }
    _interactivePromptTimer = Timer(delay, () {
      _interactivePromptTimer = null;
      unawaited(_presentInteractiveChoice(_playbackSnapshot));
    });
  }

  /// 显示已经到时的互动选项，并按接口要求暂停当前节点而不替用户选择分支。
  Future<void> _presentInteractiveChoice(PlaybackSnapshot snapshot) async {
    if (!mounted ||
        snapshot.phase != PlaybackPhase.ready ||
        !snapshot.isPlaying ||
        _interactivePromptVisible ||
        _interactiveChoiceOpening ||
        !_playerEnhancementController.canPresentInteractiveChoice) {
      return;
    }
    _interactivePromptTimer?.cancel();
    _interactivePromptTimer = null;
    _playerEnhancementController.markInteractiveChoicePresented();
    setState(() {
      _interactivePromptVisible = true;
      _completionPromptVisible = false;
      _showControls = true;
    });
    if (!_playerEnhancementController.interactiveNode!.pauseVideoForChoice ||
        !snapshot.isPlaying) {
      return;
    }
    try {
      await _playbackService.pause();
    } catch (_) {
      if (mounted) {
        _showPlayerNotice('已到达剧情选择点，请选择下一步。');
      }
    }
  }

  /// 请求当前 BV 与 CID 的章节及互动信息，旧请求由控制器令牌自动丢弃。
  @override
  Future<void> _loadPlayerEnhancements() {
    return _playerEnhancementController.load(
      bvid: _activeVideo.bvid,
      cid: _currentPart.cid,
    );
  }

  /// 保存旧分P后打开新分P，由播放后端按目标 CID 恢复该分P自己的进度。
  @override
  Future<void> _changePart(VideoPart part) async {
    final video = _activeVideo;
    if (!video.parts.any((candidate) => candidate.cid == part.cid) &&
        !(video.parts.isEmpty && video.cid == part.cid)) {
      _showPlayerNotice('视频已变化，请重新选择当前视频的分 P。');
      return;
    }
    final generation = _beginVideoNavigation();
    if (part.cid == _currentPart.cid) {
      if (_partSelectorExpanded) {
        _closePartSelector();
      }
      return;
    }
    try {
      await _checkPlaybackPart(video, part);
    } catch (_) {
      if (_isCurrentVideoNavigation(generation, bvid: video.bvid)) {
        _showPlayerNotice('该分 P 没有可用的本地缓存，仍保留当前分 P。');
      }
      return;
    }
    if (!_isCurrentVideoNavigation(generation, bvid: video.bvid)) return;
    await _deactivateFocusPlaybackForCurrentPart();
    if (!_isCurrentVideoNavigation(generation, bvid: video.bvid)) return;
    await _playbackService.pause();
    if (!_isCurrentVideoNavigation(generation, bvid: video.bvid)) return;
    _flushCurrentWatchHistoryProgress();
    _flushCurrentLearningListProgress();
    _clearSubtitlesForPart();
    _clearDanmakuForPart();
    _resetVideoShotPreview();
    setState(() {
      _currentPart = part;
      _progress = 0;
      _showControls = true;
      _resumeNotice = null;
      _partSelectorExpanded = false;
      _resetPlaybackProgressTracking();
      _interactivePromptVisible = false;
    });
    _refreshPlayerNoteIdentity();
    _shownRestoredCid = null;
    _openingResumePlan = PlaybackResumePlan.direct(part: part);
    _refreshOfflinePartState();
    _resumeNoticeTimer?.cancel();
    _resetFocusPlaybackIdentity();
    unawaited(_loadCurrentLearningListEntry());
    unawaited(_loadPlayerEnhancements());
    try {
      await _openPlaybackSource(video, part: part, quality: _currentQuality);
    } on PlatformException catch (error) {
      if (_isCurrentVideoNavigation(generation, bvid: video.bvid)) {
        _showPlaybackError('无法切换分P：${error.message ?? error.code}');
      }
    } catch (error) {
      if (_isCurrentVideoNavigation(generation, bvid: video.bvid)) {
        _showPlaybackError('无法切换分P：$error');
      }
    }
  }

  /// 打开用户明确选择的互动剧情 CID，并提前读取这个节点的下一批选择。
  Future<void> _playInteractiveChoice(InteractiveVideoChoice choice) async {
    if (_interactiveChoiceOpening) {
      return;
    }
    final video = _activeVideo;
    final generation = _beginVideoNavigation();
    setState(() {
      _interactiveChoiceOpening = true;
      _interactivePromptVisible = false;
      _completionPromptVisible = false;
    });
    await _deactivateFocusPlaybackForCurrentPart();
    if (!_isCurrentVideoNavigation(generation, bvid: video.bvid)) return;
    _flushCurrentWatchHistoryProgress();
    _flushCurrentLearningListProgress();
    _clearSubtitlesForPart();
    _clearDanmakuForPart();
    _resetVideoShotPreview();
    final VideoPart branchPart = VideoPart(
      pageNumber: _currentPart.pageNumber,
      cid: choice.cid,
      title: choice.label,
      duration: Duration.zero,
    );
    setState(() {
      _currentPart = branchPart;
      _progress = 0;
      _showControls = true;
      _resumeNotice = null;
      _resetPlaybackProgressTracking();
    });
    _refreshPlayerNoteIdentity();
    _shownRestoredCid = null;
    _openingResumePlan = PlaybackResumePlan.direct(part: branchPart);
    _refreshOfflinePartState();
    unawaited(_loadCurrentLearningListEntry());
    unawaited(_playerEnhancementController.selectChoice(choice));
    try {
      await _openPlaybackSource(
        video,
        part: branchPart,
        quality: _currentQuality,
        initialPosition: Duration.zero,
      );
    } on PlatformException catch (error) {
      if (_isCurrentVideoNavigation(generation, bvid: video.bvid)) {
        _showPlaybackError('无法打开互动剧情：${error.message ?? error.code}');
      }
    } catch (error) {
      if (_isCurrentVideoNavigation(generation, bvid: video.bvid)) {
        _showPlaybackError('无法打开互动剧情：$error');
      }
    } finally {
      if (_isCurrentVideoNavigation(generation, bvid: video.bvid)) {
        setState(() => _interactiveChoiceOpening = false);
      }
    }
  }

  /// 跳到章节开始时间，并保持用户原来的播放或暂停状态。
  Future<void> _seekToChapter(Duration position) async {
    try {
      await _seekNativeTo(position);
      if (mounted && _displayDuration > Duration.zero) {
        setState(() {
          _progress =
              (position.inMilliseconds / _displayDuration.inMilliseconds)
                  .clamp(0, 1)
                  .toDouble();
        });
      }
      _showPlayerControls();
    } catch (error) {
      if (mounted) {
        _showPlayerNotice('暂时无法跳转到这个视频分段。');
      }
    }
  }

  /// 打开独立的分段信息面板；竖屏从底部出现，横屏从右侧出现。
  Future<void> _showVideoChapterPanel() async {
    final List<VideoChapter> chapters = _playerEnhancementController.chapters;
    if (chapters.isEmpty) {
      _showPlayerNotice('当前视频没有分段信息。');
      return;
    }
    await showVideoChapterPanel(
      context: context,
      chapters: chapters,
      position: _playbackSnapshot.position,
      chapterProgressVisible:
          _playerEnhancementController.chapterProgressVisible,
      // 分段面板跳转函数把用户选择的开始时间交给原生播放器。
      onSeek: (Duration position) => unawaited(_seekToChapter(position)),
      onToggleChapterProgress:
          _playerEnhancementController.toggleChapterProgress,
    );
  }

  /// 返回当前分P在视频分P列表中的位置。
  int get _currentPartIndex => _activeVideo.parts.indexWhere(
    (VideoPart part) => part.cid == _currentPart.cid,
  );

  /// 切换到当前分P的上一集；已是第一集时保持禁用。
  void _playPreviousPart() {
    final int index = _currentPartIndex;
    if (index > 0) {
      unawaited(_changePart(_activeVideo.parts[index - 1]));
    }
  }

  /// 切换到当前分P的下一集；已是最后一集时保持禁用。
  void _playNextPart() {
    final int index = _currentPartIndex;
    if (index >= 0 && index < _activeVideo.parts.length - 1) {
      unawaited(_changePart(_activeVideo.parts[index + 1]));
    }
  }

  /// 当下层播放器夺走唯一原生通道时，重新创建纹理并打开当前视频，恢复原页面的播放所有权。
  @override
  Future<void> _restorePlaybackAfterNestedPlayer({
    required bool shouldResume,
  }) async {
    final PlaybackService service = _playbackService;
    if (service is! NativePlaybackService || service.ownsPlatformChannel) {
      return;
    }
    // 初始化会推送空状态，必须先保存原视频位置、清晰度和倍速。
    final position = _playbackSnapshot.position;
    final quality = _currentQuality;
    final speed = _playbackSpeed;
    try {
      final int? textureId = await service.initialize();
      if (!mounted) {
        return;
      }
      setState(() {
        _textureId = textureId;
        _playbackSnapshot = _playbackSnapshot.copyWith(
          phase: PlaybackPhase.loading,
          isPlaying: false,
          message: '正在恢复原视频…',
        );
      });
      _openingResumePlan = PlaybackResumePlan.direct(
        part: _currentPart,
        position: position,
        positionSource: PlaybackResumePositionSource.internalRecovery,
      );
      await _openPlaybackSource(
        _activeVideo,
        part: _currentPart,
        quality: quality,
        initialPosition: _openingResumePlan!.position,
      );
      await service.setPlaybackSpeed(speed);
      if (!shouldResume) {
        await service.pause();
      }
    } catch (error) {
      if (mounted) {
        _showPlaybackError('返回原视频时恢复播放失败：$error');
      }
    }
  }

  /// 暂停当前视频后打开指定作者主页，返回时重建被下层播放器占用的原生会话。
  Future<void> _openOwnerProfile([VideoAuthor? selectedAuthor]) async {
    final VideoAuthor author =
        selectedAuthor ??
        VideoAuthor(
          mid: _activeVideo.ownerMid,
          name: _activeVideo.ownerName,
          avatarUrl: _activeVideo.ownerAvatarUrl,
        );
    if (author.mid <= 0) {
      _showPlayerNotice('暂时没有这个 UP 主的主页编号');
      return;
    }
    final bool shouldResume = _playing;
    if (shouldResume) {
      await _playbackService.pause();
    }
    if (!mounted) {
      return;
    }
    await _showStandardSystemUiForNestedRoute();
    if (!mounted) {
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        // 用户主页构建函数传入已有昵称头像，并复用公开内容服务。
        builder: (BuildContext context) => UserProfilePage(
          mid: author.mid,
          initialName: author.name,
          initialAvatarUrl: author.avatarUrl,
          publicContentService: _publicContentService,
          videoService: _bilibiliService,
          learningListService: _learningListService,
          watchHistoryService: _watchHistoryService,
        ),
      ),
    );
    if (!mounted) {
      return;
    }
    _resumePlayerSystemUiAfterNestedRoute();
    await _restorePlaybackAfterNestedPlayer(shouldResume: shouldResume);
    if (mounted && shouldResume && !_playing) {
      await _playbackService.play();
    }
  }

  /// 查询合集条目的完整详情，再在当前原生播放器中切换，避免旧页面销毁新播放器。
  Future<void> _openCollectionVideo(VideoCollectionEntry entry) async {
    if (_openingCollectionBvid != null || entry.bvid == _activeVideo.bvid) {
      return;
    }
    final generation = _beginVideoNavigation();
    setState(() => _openingCollectionBvid = entry.bvid);
    try {
      final VideoPreview video = await _bilibiliService.lookupVideo(entry.bvid);
      if (!_isCurrentVideoNavigation(generation)) return;
      final VideoPreview previousVideo = _activeVideo;
      await _switchActiveVideo(video);
      if (mounted && _activeVideo.bvid == video.bvid) {
        _collectionVideoBackStack.add(previousVideo);
      }
    } catch (error) {
      if (mounted) {
        _showPlayerNotice('无法打开合集视频：$error');
      }
    } finally {
      if (mounted) {
        setState(() => _openingCollectionBvid = null);
      }
    }
  }

  /// 复用现有纹理打开另一支视频；学习任务可精确指定分 P 与进度，避免替换页面释放新播放器。
  @override
  Future<void> _switchActiveVideo(
    VideoPreview video, {
    LearningListEntry? learningEntry,
    bool fromBeginning = false,
  }) async {
    final generation = _beginVideoNavigation();
    final LearningListEntry? requestedLearningEntry =
        learningEntry != null && learningEntry.bvid == video.bvid
        ? learningEntry
        : null;
    int? requestedPartCid;
    if (requestedLearningEntry != null) {
      for (final VideoPart part in video.parts) {
        if (part.cid == requestedLearningEntry.partCid) {
          requestedPartCid = part.cid;
          break;
        }
      }
    }
    if (requestedLearningEntry != null && requestedPartCid == null) {
      _showPlayerNotice('原学习分 P 已失效，请重新选择；旧进度保留。');
      return;
    }
    // Reject a known invalid target before pausing or changing the current UI.
    await _deactivateFocusPlaybackForCurrentPart();
    if (!_isCurrentVideoNavigation(generation)) return;
    _notesPanelAnimationTimer?.cancel();
    _flushVideoNoteAutoSave();
    await _noteSaveCompletion?.future;
    if (!_isCurrentVideoNavigation(generation)) return;
    _flushCurrentWatchHistoryProgress();
    _flushCurrentLearningListProgress();
    await _playbackService.pause();
    if (!_isCurrentVideoNavigation(generation)) return;
    final SavedPlaybackState? savedState = await _playbackService
        .loadSavedPlaybackState(video.bvid);
    if (!_isCurrentVideoNavigation(generation)) return;
    final WatchHistoryEntry? historyEntry = requestedLearningEntry == null
        ? await _loadWatchHistoryResumeEntry(video.bvid)
        : null;
    if (!_isCurrentVideoNavigation(generation)) return;
    // 来源列表前进时从第一个分 P 的开头开始，不复用旧位置的续播。
    final PlaybackResumePlan resolvedPlan = fromBeginning
        ? PlaybackResumePlan.direct(
            part: video.parts.first,
            position: Duration.zero,
          )
        : PlaybackResumePlan.resolve(
            video: video,
            requestedPartCid: requestedPartCid,
            requestedPosition: requestedLearningEntry?.position,
            savedState: savedState,
            historyEntry: historyEntry,
          );
    final PlaybackResumePlan resumePlan = requestedLearningEntry == null
        ? resolvedPlan
        : PlaybackResumePlan.direct(
            part: resolvedPlan.part,
            position: resolvedPlan.position,
            positionSource: PlaybackResumePositionSource.requested,
          );
    final VideoPart targetPart = resumePlan.part;
    _clearSubtitlesForPart();
    _clearDanmakuForPart();
    _resetVideoShotPreview();
    if (!mounted) {
      return;
    }
    _onActiveVideoChanged(video);
    // 切离合集来源时让此前打开的保存入口失效。
    if (!_sameCollection(_activeVideo.collection, video.collection)) {
      _collectionSessionGeneration += 1;
    }
    setState(() {
      _activeVideo = video;
      _currentPart = targetPart;
      _playbackSnapshot = _playbackSnapshot.copyWith(
        phase: PlaybackPhase.loading,
        isPlaying: false,
        position: Duration.zero,
        duration: Duration.zero,
        restoredPosition: Duration.zero,
        clearMessage: true,
      );
      _progress = 0;
      _showControls = true;
      _partSelectorExpanded = false;
      _descriptionExpanded = false;
      _resumeNotice = null;
      _notesOpen = false;
      _notesLoading = false;
      _noteSaving = false;
      _noteAutoSaving = false;
      _noteAutoSavePending = false;
      _currentVideoNotes = const <VideoNote>[];
      _editingVideoNote = null;
      _noteDraftRevision++;
      _noteTitleController.clear();
      _noteBodyController.clear();
      _notePartCid = targetPart.cid;
      _includeCurrentFrame = false;
      _noteFramePath = null;
      _fullscreenNoteListCollapsed = false;
      _notesOverlayMounted = false;
      _locatedCollectionPreviewBvid = null;
      _resetPlaybackProgressTracking(learningEntry: requestedLearningEntry);
      _interactivePromptVisible = false;
      _interactiveChoiceOpening = false;
      _resetVideoInteractionState();
    });
    _refreshPlayerNoteIdentity();
    _shownRestoredCid = null;
    _openingResumePlan = resumePlan;
    _refreshOfflinePartState();
    _resumeNoticeTimer?.cancel();
    _resetFocusPlaybackIdentity();
    unawaited(_loadCurrentLearningListEntry());
    _startVideoInteractionStateLoad();
    unawaited(_loadPlayerEnhancements());
    await _openPlaybackSource(
      video,
      part: targetPart,
      quality: _currentQuality,
      initialPosition: resumePlan.position,
    );
    if (!_isCurrentVideoNavigation(generation, bvid: video.bvid)) return;
    if (resumePlan.shouldShowPartNotice && video.parts.length > 1) {
      _showPartRestoreSnackBar(targetPart.pageNumber);
    }
  }

  /// 从合集内部返回栈取出上一支视频，使返回键符合“回到切换前视频”的预期。
  @override
  Future<void> _restorePreviousCollectionVideo() async {
    if (_openingCollectionBvid != null || _collectionVideoBackStack.isEmpty) {
      return;
    }
    final VideoPreview previousVideo = _collectionVideoBackStack.removeLast();
    setState(() => _openingCollectionBvid = previousVideo.bvid);
    try {
      await _switchActiveVideo(previousVideo);
    } catch (error) {
      _collectionVideoBackStack.add(previousVideo);
      if (mounted) {
        _showPlayerNotice('无法返回上一支合集视频：$error');
      }
    } finally {
      if (mounted) {
        setState(() => _openingCollectionBvid = null);
      }
    }
  }

  /// 打开当前合集的底部列表，让用户在同一播放器内选择其他独立视频。
  /// 同步合集预览与完整面板的学习清单标记。
  Future<void> _loadCollectionLearningMembership() async {
    final entries = await _learningListService.loadEntries();
    if (mounted && !_learningListService.readFailed) {
      _collectionLearningMembership.value = {
        for (final entry in entries) entry.bvid,
      };
    }
  }

  /// 仅匹配打开入口时的合集会话，同合集内切播仍可使用原入口。
  bool _isCollectionSourceCurrent(
    VideoCollection source,
    int sessionGeneration,
  ) =>
      _collectionSessionGeneration == sessionGeneration &&
      _sameCollection(_activeVideo.collection, source);

  /// 保存流程返回时重读本地状态，覆盖其中已有成功写入的情况。
  Future<void> _refreshCollectionBatchState() async {
    if (!mounted) return;
    await Future.wait(<Future<void>>[
      _loadCollectionLearningMembership(),
      _loadCurrentLearningListEntry(),
      _loadAppFavoriteState(),
      _loadOfflineState(),
    ]);
  }

  /// 两个合集入口共用一个详情查询和分 P 选择流程。
  Future<void> _showCollectionLearningAdd(
    BuildContext context,
    String bvid,
    VideoCollection collection,
  ) async {
    final int sessionGeneration = _collectionSessionGeneration;
    if (_collectionLearningAddBusy ||
        !mounted ||
        !_isCollectionSourceCurrent(collection, sessionGeneration)) {
      return;
    }
    _collectionLearningAddBusy = true;
    try {
      final bool currentVideo = bvid == _activeVideo.bvid;
      final VideoPreview details = currentVideo
          ? _activeVideo
          : await _bilibiliService.lookupVideo(bvid);
      if (!mounted ||
          !_isCollectionSourceCurrent(collection, sessionGeneration) ||
          !context.mounted ||
          ModalRoute.isCurrentOf(context) != true) {
        return;
      }
      final bool hasLivePlayback =
          currentVideo && _playbackSnapshot.phase == PlaybackPhase.ready;
      final result = await LearningAddSheet.show(
        context,
        video: details,
        currentPart: currentVideo ? _currentPart : null,
        position: hasLivePlayback ? _playbackSnapshot.position : Duration.zero,
        service: _learningListService,
      );
      if (result == null || !mounted) return;
      await Future.wait(<Future<void>>[
        _loadCollectionLearningMembership(),
        _loadCurrentLearningListEntry(),
      ]);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('已加入所选分 P，已有进度已保留。')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('详情读取或保存失败，请重试。')));
      }
    } finally {
      _collectionLearningAddBusy = false;
    }
  }

  /// 打开完整合集，并在保存流程中核对打开时的合集与当前播放来源。
  Future<void> _showCollectionSheet(VideoCollection collection) async {
    final VideoPreview video = _activeVideo;
    final int sessionGeneration = _collectionSessionGeneration;
    unawaited(_loadCollectionLearningMembership());
    final VideoCollectionEntry? selected =
        await showModalBottomSheet<VideoCollectionEntry>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          // 合集面板构建函数提供搜索、排序、当前位置与本机观看标记。
          builder: (BuildContext sheetContext) => _CollectionPickerSheet(
            collection: collection,
            currentBvid: video.bvid,
            ownerName: video.ownerName,
            watchHistoryByBvid: _watchHistoryByBvid,
            learningMembership: _collectionLearningMembership,
            onAddLearning: (BuildContext context, String bvid) =>
                _showCollectionLearningAdd(context, bvid, collection),
            sourceIsCurrent: () =>
                mounted &&
                _isCollectionSourceCurrent(collection, sessionGeneration),
            batchActions: VideoBatchActions(
              learningService: _learningListService,
              videoService: _bilibiliService,
              appFavoritesService: _appFavoritesService,
              interactionService: _interactionService,
              downloadQueue: _downloadQueue,
              playbackPreferencesService: _playbackPreferencesService,
            ),
            onBatchFinished: _refreshCollectionBatchState,
            // 订阅状态与合集卡片共享，切换后两边同步。
            bilibiliSubscription: _collectionSubscription,
            onToggleBilibiliSubscription: () =>
                _toggleActiveCollectionSubscription(collection),
          ),
        );
    if (selected != null && mounted && selected.bvid != _activeVideo.bvid) {
      await _openCollectionVideo(selected);
    }
  }

  /// 由页面状态类提供公开 UP 主页面使用的只读内容服务。
  BilibiliPublicContentService get _publicContentService;

  /// 由页面状态类提供互动选项提示计时器；AB 协调器也声明了同名 getter。
  @override
  Timer? get _interactivePromptTimer;
  set _interactivePromptTimer(Timer? value);

  /// 由页面状态类标记互动分支是否正在打开。
  bool get _interactiveChoiceOpening;
  set _interactiveChoiceOpening(bool value);

  /// 由页面状态类标记当前正在查询的合集视频。
  String? get _openingCollectionBvid;
  set _openingCollectionBvid(String? value);

  /// 由页面状态类提供合集订阅状态，供展开面板复用。
  ValueNotifier<_CollectionSubscription> get _collectionSubscription;

  /// 由页面状态类提供合集学习清单标记，供预览与面板共享。
  ValueNotifier<Set<String>> get _collectionLearningMembership;

  /// 由页面状态类记录合集来源代次，用于让过期入口失效。
  int get _collectionSessionGeneration;
  set _collectionSessionGeneration(int value);

  /// 由页面状态类标记单条合集加入是否在途。
  bool get _collectionLearningAddBusy;
  set _collectionLearningAddBusy(bool value);

  /// 由页面状态类判断两个合集是否同一来源。
  bool _sameCollection(VideoCollection? first, VideoCollection? second);

  /// 由页面状态类重读本机收藏与离线状态，供批量保存后刷新。
  Future<void> _loadAppFavoriteState();

  /// 由页面状态类重读离线缓存状态，供批量保存后刷新。
  Future<void> _loadOfflineState();

  /// 由页面状态类实现订阅切换，展开面板与卡片共用同一逻辑。
  Future<bool> _toggleActiveCollectionSubscription(VideoCollection collection);

  /// 由页面状态类提供合集预览的滚动控制器。
  ScrollController get _collectionPreviewScrollController;

  /// 由页面状态类记录合集预览已经定位的视频。
  set _locatedCollectionPreviewBvid(String? value);

  /// 由页面状态类提供详情简介的展开状态。
  set _descriptionExpanded(bool value);

  /// 取消互动提示并释放合集预览和增强控制器。
  void _disposePlayerVideoCoordinator() {
    _interactivePromptTimer?.cancel();
    _collectionPreviewScrollController.dispose();
    _playerEnhancementController.removeListener(
      _handlePlayerEnhancementChanged,
    );
    _playerEnhancementController.dispose();
  }
}
