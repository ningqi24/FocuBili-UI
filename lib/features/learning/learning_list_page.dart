import 'package:focubili/features/common/app_network_image.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/layout/adaptive_page_frame.dart';
import '../../core/layout/floating_bottom_bar_inset.dart';
import '../../core/theme/app_theme.dart';
import '../../models/learning_list_entry.dart';
import '../../models/learning_subject_folder.dart';
import 'learning_folder_appearance.dart';
import '../../services/bilibili_service.dart';
import '../../services/learning_list_service.dart';
import '../../theme/glass.dart';
import 'learning_video_launcher.dart';
import '../../../core/ui/ui.dart';

/// 展示并管理保存在当前设备上的学习任务，不包含账号或云端同步功能。
class LearningListPage extends StatefulWidget {
  /// 创建学习清单页面；测试可注入内存服务和固定视频详情服务。
  const LearningListPage({
    super.key,
    this.learningListService,
    this.videoService,
  });

  final LearningListService? learningListService;
  final BilibiliService? videoService;

  /// 创建保存任务列表、搜索、排序和异步操作反馈的页面状态。
  @override
  State<LearningListPage> createState() => _LearningListPageState();
}

/// 管理学习清单的本机读取、搜索、手动排序、状态变更和继续学习操作。
class _LearningListPageState extends State<LearningListPage> {
  late final LearningListService _learningListService;
  late final BilibiliService _videoService;
  late final TextEditingController _searchController;
  List<LearningListEntry> _entries = const <LearningListEntry>[];
  String _query = '';
  LearningListStatus? _statusFilter;
  bool _selecting = false;
  final Set<String> _selected = {};

  /// 上一次手动点选的条目编号；Shift 连选以它为区间起点。
  String? _selectionAnchor;
  bool get _canReorder =>
      !_newestFirst &&
      !_sortSaving &&
      _query.isEmpty &&
      _statusFilter == null &&
      !_selecting &&
      !_folderBusy;
  bool _searching = false;
  bool _loading = true;
  bool _reordering = false;
  String? _openingStableId;
  String? _updatingStableId;
  bool _newestFirst = false;
  bool _sortSaving = false;
  List<LearningSubjectFolder> _folders = const <LearningSubjectFolder>[];
  bool _allFolders = true;
  String? _folderId;
  bool _folderBusy = false;

  /// 初始化服务、搜索控制器并读取设备上已有的学习任务。
  @override
  void initState() {
    super.initState();
    _learningListService = widget.learningListService ?? LearningListService();
    _videoService = widget.videoService ?? BilibiliVideoInfoService();
    _searchController = TextEditingController();
    unawaited(_reloadEntries(loadSort: true));
  }

  /// 页面销毁时释放搜索控制器，避免输入资源残留在内存中。
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// 重新读取本机任务；刷新期间保留旧列表，避免界面突然跳为空白。
  Future<void> _reloadEntries({bool loadSort = false}) async {
    if (mounted) {
      setState(() => _loading = true);
    }
    final LearningListState state = await _learningListService.loadState();
    final List<LearningListEntry> entries = state.entries;
    final bool? newestFirst = loadSort
        ? await _learningListService.loadNewestFirst().catchError(
            (Object _) => false,
          )
        : null;
    if (!mounted) {
      return;
    }
    setState(() {
      if (!_learningListService.readFailed) {
        _entries = entries;
        _folders = state.folders;
        if (_folderId != null &&
            !_folders.any((LearningSubjectFolder f) => f.id == _folderId)) {
          _folderId = null;
          _allFolders = false;
        }
      }
      if (newestFirst != null) _newestFirst = newestFirst;
      _loading = false;
    });
  }

  /// 切换“最近加入优先 / 手动顺序”；保存失败保留原排序并提示。
  Future<void> _setNewestFirst(bool value) async {
    if (_sortSaving || _reordering || value == _newestFirst) return;
    setState(() => _sortSaving = true);
    try {
      await _learningListService.saveNewestFirst(value);
      if (mounted) setState(() => _newestFirst = value);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('学习清单排序保存失败，请重试。')));
      }
    } finally {
      if (mounted) setState(() => _sortSaving = false);
    }
  }

  /// 打开 AppBar 内的搜索输入框，并让软键盘立即聚焦到学习清单关键词。
  void _openSearch() {
    setState(() => _searching = true);
  }

  /// 关闭搜索、清空关键词并恢复完整学习清单的手动排序能力。
  void _closeSearch() {
    _searchController.clear();
    setState(() {
      _query = '';
      _searching = false;
    });
  }

  /// 更新搜索关键词；只过滤当前已读取的本机任务，不会把关键词发送到网络。
  void _updateQuery(String value) {
    setState(() => _query = value.trim().toLowerCase());
  }

  /// 判断一条任务是否匹配当前状态筛选和本机搜索词。
  bool _matchesQuery(LearningListEntry entry) {
    if (_statusFilter != null && entry.status != _statusFilter) return false;
    return _matchesTextQuery(entry);
  }

  /// 判断一条任务是否匹配标题、UP 主、分 P 标题或 P 序号的本机搜索词。
  bool _matchesTextQuery(LearningListEntry entry) {
    if (_query.isEmpty) {
      return true;
    }
    final String haystack = <String>[
      entry.title,
      entry.ownerName,
      entry.partTitle,
      'p${entry.partPageNumber}',
      if (entry.folderId != null) _folderName(entry.folderId),
    ].join('\n').toLowerCase();
    return haystack.contains(_query);
  }

  /// 处理条目勾选：按住 Shift 时选中"锚点条目 → 当前条目"之间全部项。
  ///
  /// 区间按页面实际显示顺序计算（未完成区在前、已完成区在后），与用户
  /// 眼下看到的顺序一致；锚点不存在或与当前条目同组之外时退化为普通切换。
  void _toggleSelection(LearningListEntry entry, bool? checked) {
    final bool shift = HardwareKeyboard.instance.isShiftPressed;
    final String? anchor = _selectionAnchor;
    if (shift && anchor != null && anchor != entry.stableId) {
      final List<String> order = <String>[
        for (final item in _activeEntries) item.stableId,
        for (final item in _completedEntries) item.stableId,
      ];
      final int from = order.indexOf(anchor);
      final int to = order.indexOf(entry.stableId);
      if (from >= 0 && to >= 0) {
        final int start = from < to ? from : to;
        final int end = from < to ? to : from;
        setState(() {
          // Shift 连选一律追加选中，避免"取消一段"这种少见但易误解的操作。
          for (int i = start; i <= end; i++) {
            _selected.add(order[i]);
          }
        });
        return;
      }
    }
    setState(() {
      if (checked == true) {
        _selected.add(entry.stableId);
      } else {
        _selected.remove(entry.stableId);
      }
      // 单击/取消时把锚点移到当前条目。
      _selectionAnchor = entry.stableId;
    });
  }

  /// 按当前排序模式返回已筛选任务；最近加入优先不改变磁盘上的手动顺序。
  List<LearningListEntry> _visibleEntries({required bool completed}) {
    final List<LearningListEntry> entries = _entries
        .where(
          (LearningListEntry entry) =>
              (entry.status == LearningListStatus.completed) == completed &&
              _matchesQuery(entry) &&
              (_allFolders || entry.folderId == _folderId),
        )
        .toList(growable: false);
    if (_newestFirst) {
      entries.sort((LearningListEntry a, LearningListEntry b) {
        final int newest = b.addedAt.compareTo(a.addedAt);
        if (newest != 0) return newest;
        final int manual = a.sortOrder.compareTo(b.sortOrder);
        return manual == 0 ? a.stableId.compareTo(b.stableId) : manual;
      });
    }
    return entries;
  }

  /// 返回未完成任务；服务已保证手动顺序，最近加入优先时按加入时间重排。
  List<LearningListEntry> get _activeEntries =>
      _visibleEntries(completed: false);

  /// 返回已完成任务；它们始终在页面底部独立分区显示。
  List<LearningListEntry> get _completedEntries =>
      _visibleEntries(completed: true);

  /// 查询任务视频详情并打开播放器，返回后刷新可能由播放器更新的学习进度。
  Future<void> _openEntry(LearningListEntry entry) async {
    if (_openingStableId != null || _updatingStableId != null || _reordering) {
      return;
    }
    setState(() => _openingStableId = entry.stableId);
    try {
      await LearningVideoLauncher.open(
        context,
        entry,
        service: _videoService,
        learningListService: _learningListService,
      );
      if (mounted) {
        await _reloadEntries();
      }
    } catch (_) {
      _showSaveError();
    } finally {
      if (mounted) {
        setState(() => _openingStableId = null);
      }
    }
  }

  /// 更新指定视频分 P 的状态，并用服务返回的分区顺序刷新当前页面。
  Future<void> _changeStatus(
    LearningListEntry entry,
    LearningListStatus status,
  ) async {
    if (_updatingStableId != null || entry.status == status || _reordering) {
      return;
    }
    setState(() => _updatingStableId = entry.stableId);
    try {
      final List<LearningListEntry> updated = await _learningListService
          .updateStatus(entry.bvid, status, partCid: entry.partCid);
      if (!mounted) {
        return;
      }
      setState(() => _entries = updated);
    } catch (_) {
      _showSaveError();
    } finally {
      if (mounted) {
        setState(() => _updatingStableId = null);
      }
    }
  }

  /// 询问后移除单个视频分 P，避免误触清掉同一视频的其他学习计划。
  Future<void> _confirmRemove(LearningListEntry entry) async {
    final bool? confirmed = await showAppGlassDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AppGlassAlertDialog(
        title: '移出学习清单',
        content:
            '确定移除“${entry.title}”的 P${entry.partPageNumber} 吗？观看记录和笔记不会被删除。',
        actions: <Widget>[
          TextButton(
            // 取消函数只关闭确认框，保持学习任务不变。
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            // 确认函数把决定返回页面，再由本机服务执行只移除当前分 P 的操作。
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('移除'),
          ),
        ],
      ),
    );
    if (confirmed != true ||
        !mounted ||
        _updatingStableId != null ||
        _reordering) {
      return;
    }
    setState(() => _updatingStableId = entry.stableId);
    try {
      final List<LearningListEntry> updated = await _learningListService.remove(
        entry.bvid,
        partCid: entry.partCid,
      );
      if (mounted) {
        setState(() => _entries = updated);
      }
    } catch (_) {
      _showSaveError();
    } finally {
      if (mounted) {
        setState(() => _updatingStableId = null);
      }
    }
  }

  /// 按拖拽结果持久化未完成任务顺序；搜索期间禁用拖拽，避免只排序局部结果。
  Future<void> _reorderActiveEntries(int oldIndex, int newIndex) async {
    if (!_canReorder || _reordering || _updatingStableId != null) {
      return;
    }
    final List<LearningListEntry> activeEntries = _activeEntries;
    if (oldIndex < 0 || oldIndex >= activeEntries.length) {
      return;
    }
    final int targetIndex = newIndex;
    if (targetIndex < 0 || targetIndex >= activeEntries.length) {
      return;
    }
    final List<LearningListEntry> reordered = List<LearningListEntry>.of(
      activeEntries,
    );
    final LearningListEntry moved = reordered.removeAt(oldIndex);
    reordered.insert(targetIndex, moved);
    setState(() => _reordering = true);
    try {
      final List<LearningListEntry> updated = await _learningListService
          .reorderIncomplete(
            reordered
                .map((LearningListEntry entry) => entry.stableId)
                .toList(growable: false),
            folderId: _folderId,
            withinFolder: !_allFolders,
          );
      if (mounted) {
        setState(() => _entries = updated);
      }
    } catch (_) {
      _showSaveError();
    } finally {
      if (mounted) {
        setState(() => _reordering = false);
      }
    }
  }

  Future<void> _removeSelected() async {
    final confirmed = await showAppGlassDialog<bool>(
      context: context,
      builder: (dialog) => AppGlassAlertDialog(
        title: '移除所选学习任务',
        content: '移除 ${_selected.length} 条任务？观看记录和笔记保留。',
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('移除'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final entries = await _learningListService.removeBatch(Set.of(_selected));
      if (mounted) {
        setState(() {
          _entries = entries;
          _selected.clear();
          _selectionAnchor = null;
        });
      }
    } catch (_) {
      _showSaveError();
    }
  }

  Future<void> _changeSelected(LearningListStatus status) async {
    try {
      final entries = await _learningListService.updateStatuses(
        Set.of(_selected),
        status,
      );
      if (mounted) {
        setState(() {
          _entries = entries;
          _selected.clear();
          _selectionAnchor = null;
        });
      }
    } catch (_) {
      _showSaveError();
    }
  }

  String _folderName(String? id) {
    for (final LearningSubjectFolder folder in _folders) {
      if (folder.id == id) return folder.name;
    }
    return '未分组';
  }

  /// 应用分组变更后的完整状态，并在当前分组消失时回退到全部。
  void _applyFolderState(LearningListState state) {
    _entries = state.entries;
    _folders = state.folders;
    if (_folderId != null &&
        !_folders.any((LearningSubjectFolder f) => f.id == _folderId)) {
      _folderId = null;
      _allFolders = false;
    }
  }

  /// 新建或编辑分组；名称、图标、颜色在底部弹窗中编辑。
  Future<void> _editFolder([LearningSubjectFolder? folder]) async {
    if (_folderBusy) return;
    var name = folder?.name ?? '';
    var iconId = learningFolderIcon(folder?.iconId ?? '').id;
    var colorId = learningFolderColor(folder?.colorId ?? '').id;
    String? error;
    var saving = false;
    final result = await showModalBottomSheet<LearningListState>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, updateSheet) {
          Future<void> save() async {
            if (saving) return;
            updateSheet(() {
              saving = true;
              error = null;
            });
            try {
              final LearningListState saved = folder == null
                  ? await _learningListService.createFolder(
                      name,
                      iconId: iconId,
                      colorId: colorId,
                    )
                  : await _learningListService.renameFolder(
                      folder.id,
                      name,
                      iconId: iconId,
                      colorId: colorId,
                    );
              if (sheet.mounted) Navigator.pop(sheet, saved);
            } catch (exception) {
              if (sheet.mounted) {
                updateSheet(() {
                  saving = false;
                  error = exception is ArgumentError
                      ? exception.message.toString()
                      : '未保存，请重试';
                });
              }
            }
          }

          Future<void> delete() async {
            if (saving || folder == null) return;
            updateSheet(() => saving = true);
            final bool deleted = await _deleteFolder(folder);
            if (!sheet.mounted) return;
            if (deleted) {
              Navigator.pop(sheet);
            } else {
              updateSheet(() => saving = false);
            }
          }

          final ColorScheme colors = Theme.of(sheet).colorScheme;
          final double inset = MediaQuery.viewInsetsOf(sheet).bottom;
          final double maxHeight =
              (MediaQuery.sizeOf(sheet).height * 0.92 - inset).clamp(
                120.0,
                double.infinity,
              );
          return PopScope(
            canPop: !saving,
            child: Padding(
              padding: EdgeInsets.only(bottom: inset),
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 600,
                    maxHeight: maxHeight,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 12, 12, 0),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                folder == null ? '新建分组' : '编辑分组',
                                style: Theme.of(sheet).textTheme.titleLarge,
                              ),
                            ),
                            IconButton(
                              tooltip: '关闭',
                              onPressed: saving
                                  ? null
                                  : () => Navigator.pop(sheet),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                      ),
                      Flexible(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  LearningFolderBadge(
                                    key: const Key('learning-folder-preview'),
                                    iconId: iconId,
                                    colorId: colorId,
                                    size: 36,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextFormField(
                                      key: const Key('learning-folder-name'),
                                      initialValue: name,
                                      maxLength: LearningSubjectFolder
                                          .maximumNameCharacters,
                                      enabled: !saving,
                                      decoration: InputDecoration(
                                        labelText: '分组名称',
                                        hintText: '例如：数学、英语',
                                        counterText: '',
                                        filled: true,
                                        fillColor: colors.surfaceContainerLow,
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              sheet.tokens.radii.panelSmall,
                                          borderSide: BorderSide.none,
                                        ),
                                        errorText: error,
                                        errorMaxLines: 3,
                                      ),
                                      onChanged: (value) => name = value,
                                      onFieldSubmitted: (_) => save(),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                '分组图标',
                                style: Theme.of(sheet).textTheme.titleSmall,
                              ),
                              const SizedBox(height: 8),
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final int columns =
                                      (constraints.maxWidth / 48).floor().clamp(
                                        1,
                                        6,
                                      );
                                  return GridView.count(
                                    crossAxisCount: columns,
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    children: <Widget>[
                                      for (final item in learningFolderIcons)
                                        Semantics(
                                          label: item.label,
                                          button: true,
                                          selected: item.id == iconId,
                                          child: Tooltip(
                                            message: item.label,
                                            child: InkWell(
                                              key: Key(
                                                'learning-folder-icon-${item.id}',
                                              ),
                                              borderRadius:
                                                  sheet.tokens.radii.chip,
                                              onTap: saving
                                                  ? null
                                                  : () => updateSheet(
                                                      () => iconId = item.id,
                                                    ),
                                              child: Container(
                                                margin: const EdgeInsets.all(3),
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      sheet.tokens.radii.chip,
                                                  color: item.id == iconId
                                                      ? colors.primaryContainer
                                                      : colors
                                                            .surfaceContainerLow,
                                                  border: Border.all(
                                                    color: item.id == iconId
                                                        ? Theme.of(
                                                            sheet,
                                                          ).colorScheme.primary
                                                        : sheet
                                                              .tokens
                                                              .colors
                                                              .transparent,
                                                    width: 2,
                                                  ),
                                                ),
                                                child: Center(
                                                  child: LearningFolderGlyph(
                                                    iconId: item.id,
                                                    size: 22,
                                                    color: item.id == iconId
                                                        ? colors
                                                              .onPrimaryContainer
                                                        : colors
                                                              .onSurfaceVariant,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 16),
                              Text(
                                '颜色',
                                style: Theme.of(sheet).textTheme.titleSmall,
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                children: <Widget>[
                                  for (final item in learningFolderColors)
                                    Semantics(
                                      label: item.label,
                                      button: true,
                                      selected: item.id == colorId,
                                      child: Tooltip(
                                        message: item.label,
                                        child: InkWell(
                                          key: Key(
                                            'learning-folder-color-${item.id}',
                                          ),
                                          borderRadius:
                                              sheet.tokens.radii.panel,
                                          onTap: saving
                                              ? null
                                              : () => updateSheet(
                                                  () => colorId = item.id,
                                                ),
                                          child: SizedBox.square(
                                            dimension: 48,
                                            child: Center(
                                              child: Container(
                                                width: 28,
                                                height: 28,
                                                decoration: BoxDecoration(
                                                  color: item.color,
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: item.id == colorId
                                                        ? Theme.of(sheet)
                                                              .colorScheme
                                                              .onSurface
                                                        : sheet
                                                              .tokens
                                                              .colors
                                                              .transparent,
                                                    width: 2,
                                                  ),
                                                ),
                                                child: item.id == colorId
                                                    ? const Icon(
                                                        Icons.check,
                                                        size: 17,
                                                        color: AppPalette.black,
                                                      )
                                                    : null,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                        child: SafeArea(
                          top: false,
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final Widget saveButton = FilledButton(
                                key: const Key('save-learning-folder'),
                                onPressed: saving ? null : save,
                                child: Text(
                                  saving
                                      ? '保存中'
                                      : folder == null
                                      ? '创建分组'
                                      : '保存',
                                ),
                              );
                              if (folder == null) {
                                return SizedBox(
                                  width: double.infinity,
                                  child: saveButton,
                                );
                              }
                              final Widget deleteButton = TextButton(
                                key: const Key('delete-learning-folder'),
                                onPressed: saving ? null : delete,
                                style: TextButton.styleFrom(
                                  foregroundColor: colors.error,
                                ),
                                child: const Text('删除分组'),
                              );
                              final double scale =
                                  MediaQuery.textScalerOf(context).scale(14) /
                                  14;
                              if (constraints.maxWidth < 180 * scale) {
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: <Widget>[deleteButton, saveButton],
                                );
                              }
                              return Row(
                                children: <Widget>[
                                  deleteButton,
                                  const SizedBox(width: 12),
                                  Expanded(child: saveButton),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
    if (result != null && mounted) setState(() => _applyFolderState(result));
  }

  Future<bool> _deleteFolder(LearningSubjectFolder folder) async {
    final bool? confirmed = await showAppGlassDialog<bool>(
      context: context,
      builder: (dialog) => AppGlassAlertDialog(
        scrollable: true,
        title: '删除学科分组',
        content: '删除“${folder.name}”？组内学习任务会移到“未分组”，学习进度、观看记录和笔记保留。',
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('取消'),
          ),
          FilledButton(
            key: const Key('confirm-delete-learning-folder'),
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('删除分组'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _folderBusy) return false;
    return _changeFolders(() => _learningListService.deleteFolder(folder.id));
  }

  Future<bool> _changeFolders(
    Future<LearningListState> Function() action,
  ) async {
    if (_folderBusy) return false;
    setState(() => _folderBusy = true);
    try {
      final LearningListState state = await action();
      if (mounted) {
        setState(() {
          _applyFolderState(state);
          _selected.clear();
          _selectionAnchor = null;
        });
      }
      return true;
    } catch (_) {
      _showSaveError();
      return false;
    } finally {
      if (mounted) setState(() => _folderBusy = false);
    }
  }

  /// 把选中的任务移动到某个分组或“未分组”。
  Future<void> _moveToFolder(Set<String> ids) async {
    if (_folderBusy || ids.isEmpty) return;
    final String? destination = await showDialog<String>(
      context: context,
      builder: (dialog) => SimpleDialog(
        title: const Text('移动到学科分组'),
        children: <Widget>[
          SimpleDialogOption(
            key: const Key('move-folder-ungrouped'),
            onPressed: () => Navigator.pop(dialog, ''),
            child: const Text('未分组'),
          ),
          for (final folder in _folders)
            SimpleDialogOption(
              key: Key('move-folder-${folder.id}'),
              onPressed: () => Navigator.pop(dialog, folder.id),
              child: Text(folder.name),
            ),
          if (_folders.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('可先在清单顶部新建学科分组。'),
            ),
        ],
      ),
    );
    if (destination == null || !mounted) return;
    await _changeFolders(
      () => _learningListService.moveEntries(
        ids,
        destination.isEmpty ? null : destination,
      ),
    );
  }

  void _showSaveError() {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('未保存，请检查设备存储后重试')));
    }
  }

  // 每周目标任务数
  static const int _weeklyGoalTasks = 5;

  /// 返回最近 7 天内标记完成的任务数，作为本周进度概览的计算口径。
  int get _weekDoneCount {
    final DateTime weekStart = DateTime.now().subtract(
      const Duration(days: 7), // token-allow: 逻辑时长，本周目标任务统计窗口（最近 7 天）
    );
    return _entries
        .where(
          (LearningListEntry entry) =>
              entry.status == LearningListStatus.completed &&
              entry.updatedAt.isAfter(weekStart),
        )
        .length;
  }

  /// 把更新时间格式化为“今天 / 昨天 / N 天前 / M 月 D 日”式相对时间。
  String _formatRelativeDate(DateTime value) {
    final DateTime now = DateTime.now();
    final int days = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(value.year, value.month, value.day)).inDays;
    if (days <= 0) return '今天';
    if (days == 1) return '昨天';
    if (days < 7) return '$days 天前';
    return '${value.month} 月 ${value.day} 日';
  }

  /// 返回任务行元信息：学习中显示百分比，未开始显示时长，已完成显示更新时间。
  String _entryMetaText(LearningListEntry entry, double progress) {
    switch (entry.status) {
      case LearningListStatus.learning:
        return '已学 ${(progress * 100).round()}%';
      case LearningListStatus.notStarted:
        return entry.duration > Duration.zero
            ? '约 ${entry.duration.inMinutes} 分钟'
            : '时长未知';
      case LearningListStatus.completed:
        return _formatRelativeDate(entry.updatedAt);
    }
  }

  /// 创建中性药丸状态徽标，强调色只留给进度、CTA 与选中态。
  Widget _buildStatusBadge(LearningListStatus status) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppTheme.sunkenOf(context),
        borderRadius: context.tokens.radii.pill,
        border: Border.all(color: AppTheme.ruleOf(context)),
      ),
      child: Text(
        status.label,
        style: textTheme.labelSmall?.copyWith(
          color: colors.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  /// 创建无网络封面或图片加载失败时的本地占位区域。
  Widget _buildThumbnail(LearningListEntry entry) {
    if (entry.thumbnailUrl.isEmpty) {
      return _buildThumbnailPlaceholder();
    }
    return AppNetworkImage(
      imageUrl: entry.thumbnailUrl,
      fit: BoxFit.cover,
      errorWidget: (BuildContext context, String url, Object error) =>
          _buildThumbnailPlaceholder(),
    );
  }

  /// 创建学习任务封面缺失时使用的固定视频图标。
  Widget _buildThumbnailPlaceholder() {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: AppTheme.sunkenOf(context),
      child: Center(
        child: Icon(Icons.menu_book_outlined, color: colors.onSurfaceVariant),
      ),
    );
  }

  /// 创建一条带状态切换、继续学习、分 P 信息和移除入口的学习任务卡片。
  Widget _buildEntryCard(LearningListEntry entry, {int? reorderIndex}) {
    final bool opening = _openingStableId == entry.stableId;
    final bool updating = _updatingStableId == entry.stableId;
    final bool completed = entry.status == LearningListStatus.completed;
    final double progress = entry.duration > Duration.zero
        ? (entry.position.inMilliseconds / entry.duration.inMilliseconds)
              .clamp(0, 1)
              .toDouble()
        : 0;
    return Card(
      key: Key('learning-list-${entry.stableId}'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: <Widget>[
          ListTile(
            contentPadding: const EdgeInsets.fromLTRB(12, 10, 8, 4),
            leading: _selecting
                ? Checkbox(
                    value: _selected.contains(entry.stableId),
                    onChanged: (checked) => _toggleSelection(entry, checked),
                  )
                : SizedBox(
                    width: 96,
                    height: 60,
                    child: ClipRRect(
                      borderRadius: context.tokens.radii.panelSmall,
                      child: _buildThumbnail(entry),
                    ),
                  ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  entry.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    _buildStatusBadge(entry.status),
                    const SizedBox(width: 8),
                    if (entry.folderId != null) ...<Widget>[
                      LearningFolderBadge(
                        iconId: learningFolderIcon(
                          _folders
                              .firstWhere(
                                (LearningSubjectFolder f) =>
                                    f.id == entry.folderId,
                                orElse: () => const LearningSubjectFolder(
                                  id: '',
                                  name: '',
                                ),
                              )
                              .iconId,
                        ).id,
                        colorId: learningFolderColor(
                          _folders
                              .firstWhere(
                                (LearningSubjectFolder f) =>
                                    f.id == entry.folderId,
                                orElse: () => const LearningSubjectFolder(
                                  id: '',
                                  name: '',
                                ),
                              )
                              .colorId,
                        ).id,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          _folderName(entry.folderId),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(
                        'P${entry.partPageNumber} ${entry.partTitle} · ${entry.ownerName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: LinearProgressIndicator(
                        value: completed ? 1 : progress,
                        minHeight: 5,
                        borderRadius: context.tokens.radii.pill,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      _entryMetaText(entry, progress),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (updating)
                  const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  PopupMenuButton<LearningListStatus>(
                    key: Key('learning-status-${entry.stableId}'),
                    tooltip: '修改学习状态',
                    // 状态选择函数只改变本机清单状态，不会开始或停止播放器。
                    onSelected: (LearningListStatus status) =>
                        unawaited(_changeStatus(entry, status)),
                    itemBuilder: (BuildContext context) => LearningListStatus
                        .values
                        .map(
                          (LearningListStatus status) =>
                              PopupMenuItem<LearningListStatus>(
                                value: status,
                                child: Row(
                                  children: <Widget>[
                                    Icon(
                                      status == entry.status
                                          ? Icons.check_circle_rounded
                                          : Icons.circle_outlined,
                                      color: status == entry.status
                                          ? Theme.of(
                                              context,
                                            ).colorScheme.primary
                                          : Theme.of(
                                              context,
                                            ).colorScheme.onSurfaceVariant,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(status.label),
                                  ],
                                ),
                              ),
                        )
                        .toList(growable: false),
                  ),
                if (reorderIndex != null) ...<Widget>[
                  const SizedBox(width: 2),
                  ReorderableDragStartListener(
                    index: reorderIndex,
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.drag_handle_rounded),
                    ),
                  ),
                ],
              ],
            ),
            // 条目点击函数查询新鲜视频详情，再恢复这个分 P 独立保存的进度。
            onTap: opening || updating || _reordering
                ? null
                : () => unawaited(_openEntry(entry)),
          ),
          Divider(height: 1, thickness: 1, color: AppTheme.ruleOf(context)),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 2, 8, 6),
            child: Row(
              children: <Widget>[
                const Spacer(),
                TextButton.icon(
                  key: Key('continue-learning-${entry.stableId}'),
                  // 继续按钮只为未完成项目打开播放器；已完成项目仍可点击卡片回看，但不参与顺序继续学习。
                  onPressed: opening || updating || _reordering || completed
                      ? null
                      : () => unawaited(_openEntry(entry)),
                  icon: opening
                      ? const SizedBox.square(
                          dimension: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          completed
                              ? Icons.task_alt_rounded
                              : Icons.play_arrow_rounded,
                          size: 18,
                        ),
                  label: Text(completed ? '已完成' : '继续学习'),
                ),
                IconButton(
                  key: Key('remove-learning-${entry.stableId}'),
                  // 移除按钮函数先要求确认，观看记录、笔记和其他分 P 都不会被删除。
                  onPressed: opening || updating || _reordering
                      ? null
                      : () => unawaited(_confirmRemove(entry)),
                  icon: const Icon(Icons.delete_outline_rounded),
                  tooltip: '移出学习清单',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 创建置顶的本周进度概览卡：标签、大号百分比、进度条和周目标提示行。
  Widget _buildWeeklyProgressCard() {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final int weekDone = _weekDoneCount;
    final double percent = (weekDone / _weeklyGoalTasks).clamp(0, 1).toDouble();
    final int remaining = weekDone >= _weeklyGoalTasks
        ? 0
        : _weeklyGoalTasks - weekDone;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Expanded(
                  child: Text(
                    '本周进度',
                    style: textTheme.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                Text(
                  '${(percent * 100).round()}%',
                  style: textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: percent,
              minHeight: 6,
              borderRadius: context.tokens.radii.pill,
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Icon(
                  remaining == 0 ? Icons.task_alt_rounded : Icons.flag_outlined,
                  size: 15,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    remaining == 0 ? '本周目标已达成' : '再完成 $remaining 个任务即可达成周目标',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 学科分组筛选行：全部 / 未分组 / 各分组，右侧新建入口。
  Widget _buildFolderHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Expanded(
              child: Text(
                '学科分组',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            IconButton(
              key: const Key('create-learning-folder'),
              tooltip: '新建学科分组',
              onPressed: _folderBusy ? null : () => _editFolder(),
              icon: const Icon(Icons.create_new_folder_outlined),
            ),
          ],
        ),
        LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    key: const Key('learning-folder-all'),
                    label: Text('全部学科（${_entries.length}）'),
                    selected: _allFolders,
                    onSelected: (_) => setState(() {
                      _allFolders = true;
                      _selected.clear();
                      _selectionAnchor = null;
                    }),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    key: const Key('learning-folder-ungrouped'),
                    label: Text(
                      '未分组（${_entries.where((entry) => entry.folderId == null).length}）',
                    ),
                    selected: !_allFolders && _folderId == null,
                    onSelected: (_) => setState(() {
                      _allFolders = false;
                      _folderId = null;
                      _selected.clear();
                      _selectionAnchor = null;
                    }),
                  ),
                ),
                for (final folder in _folders)
                  _buildFolderChip(folder, maxWidth: constraints.maxWidth),
              ],
            ),
          ),
        ),
        if (_folderBusy) const LinearProgressIndicator(),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildFolderChip(
    LearningSubjectFolder folder, {
    required double maxWidth,
  }) {
    final bool selected = !_allFolders && _folderId == folder.id;
    final int count = _entries
        .where((entry) => entry.folderId == folder.id)
        .length;
    final String suffix = '（$count）';
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: InputChip(
          key: Key('learning-folder-${folder.id}'),
          selected: selected,
          showCheckmark: false,
          avatar: Center(
            child: LearningFolderBadge(
              iconId: folder.iconId,
              colorId: folder.colorId,
              size: 22,
            ),
          ),
          label: Semantics(
            label: '${folder.name}$suffix',
            excludeSemantics: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Flexible(
                  child: Text(
                    folder.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(suffix),
              ],
            ),
          ),
          onSelected: (_) => setState(() {
            _allFolders = false;
            _folderId = folder.id;
            _selected.clear();
            _selectionAnchor = null;
          }),
          padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 4, 8),
          deleteIcon: Icon(
            Icons.more_vert,
            key: Key('manage-learning-folder-${folder.id}'),
            size: 16,
          ),
          deleteIconBoxConstraints: const BoxConstraints.tightFor(
            width: 24,
            height: 16,
          ),
          deleteButtonTooltipMessage: '管理${folder.name}分组',
          onDeleted: _folderBusy ? null : () => _editFolder(folder),
        ),
      ),
    );
  }

  /// 创建页头副文案、本周进度概览卡、带计数的筛选 chips 和拖拽排序说明。
  Widget _buildListHeader() {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final int completedTotal = _entries
        .where(
          (LearningListEntry entry) =>
              entry.status == LearningListStatus.completed,
        )
        .length;
    final List<LearningListEntry> matched = _entries
        .where((LearningListEntry entry) => _matchesTextQuery(entry))
        .toList(growable: false);
    int countOf(LearningListStatus status) => matched
        .where((LearningListEntry entry) => entry.status == status)
        .length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (_learningListService.readFailed)
            const Text('学习清单读取失败，原数据保留。请重试。'),
          Text(
            '${_entries.length} 个任务 · 已完成 $completedTotal 个',
            style: textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          _buildWeeklyProgressCard(),
          const SizedBox(height: 12),
          _buildFolderHeader(),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              ChoiceChip(
                label: const Text('全部'),
                showCheckmark: false,
                selected: _statusFilter == null,
                onSelected: (_) => setState(() => _statusFilter = null),
              ),
              for (final (LearningListStatus status, int count)
                  in <(LearningListStatus, int)>[
                    (
                      LearningListStatus.learning,
                      countOf(LearningListStatus.learning),
                    ),
                    (
                      LearningListStatus.notStarted,
                      countOf(LearningListStatus.notStarted),
                    ),
                    (
                      LearningListStatus.completed,
                      countOf(LearningListStatus.completed),
                    ),
                  ])
                ChoiceChip(
                  label: Text('${status.label}（$count）'),
                  showCheckmark: false,
                  selected: _statusFilter == status,
                  onSelected: (_) => setState(() => _statusFilter = status),
                ),
            ],
          ),
          if (_selecting)
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => setState(() {
                    _selected.addAll(
                      [
                        ..._activeEntries,
                        ..._completedEntries,
                      ].map((e) => e.stableId),
                    );
                  }),
                  child: const Text('选择当前结果'),
                ),
                TextButton(
                  onPressed: _selected.isEmpty
                      ? null
                      : () => _moveToFolder(Set.of(_selected)),
                  child: const Text('移动到分组'),
                ),
                TextButton(
                  onPressed: _selected.isEmpty ? null : _removeSelected,
                  child: Text('移除所选（${_selected.length}）'),
                ),
                for (final status in LearningListStatus.values)
                  TextButton(
                    onPressed: _selected.isEmpty
                        ? null
                        : () => _changeSelected(status),
                    child: Text('标为${status.label}'),
                  ),
              ],
            ),
          const SizedBox(height: 12),
          Text(
            _query.isEmpty ? '待学习' : '搜索结果',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            _canReorder
                ? '拖动右侧图标调整学习顺序；完成后会自动移到列表末尾。'
                : '筛选或多选时不能拖拽，恢复全部后可调整顺序。',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (_reordering) ...<Widget>[
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
          ],
        ],
      ),
    );
  }

  /// 创建已完成分区和搜索无结果提示，让完成任务与待学习任务视觉分隔。
  Widget _buildListFooter(List<LearningListEntry> completedEntries) {
    final List<LearningListEntry> activeEntries = _activeEntries;
    if (activeEntries.isEmpty && completedEntries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 64, 24, 32),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.search_off_rounded, size: 52),
              const SizedBox(height: 12),
              Text(_query.isEmpty ? '还没有学习任务' : '没有匹配的学习任务'),
              const SizedBox(height: 6),
              Text(
                _query.isEmpty
                    ? '在搜索、视频详情或合集条目中加入某个分 P 吧。'
                    : '试试视频标题、UP 主、分 P 标题或 P 序号。',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }
    if (completedEntries.isEmpty) {
      return const SizedBox(height: 28);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  '已完成 · ${completedEntries.length}',
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              const Expanded(child: Divider()),
            ],
          ),
          const SizedBox(height: 10),
          ...completedEntries.expand(
            (LearningListEntry entry) => <Widget>[
              _buildEntryCard(entry),
              const SizedBox(height: 10),
            ],
          ),
        ],
      ),
    );
  }

  /// 创建可下拉刷新、可拖拽未完成任务，并把已完成任务固定在末尾的列表主体。
  Widget _buildBody() {
    if (_loading && _entries.isEmpty) {
      // 首屏骨架：保持列表节奏，避免转圈消失后整页重排。
      return const AppSkeletonList(itemCount: 5, itemHeight: 104);
    }
    final List<LearningListEntry> activeEntries = _activeEntries;
    final List<LearningListEntry> completedEntries = _completedEntries;
    return RefreshIndicator(
      // 下拉刷新函数重新读取本机任务，不会访问网络。
      onRefresh: _reloadEntries,
      child: ReorderableListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(bottom: FloatingBottomBarInset.of(context)),
        buildDefaultDragHandles: false,
        header: _buildListHeader(),
        footer: _buildListFooter(completedEntries),
        itemCount: activeEntries.length,
        // 构建函数只为未完成条目提供拖动手柄，完成条目由 footer 固定在末尾分区。
        itemBuilder: (BuildContext context, int index) => Padding(
          key: Key('reorder-learning-list-${activeEntries[index].stableId}'),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: _buildEntryCard(
            activeEntries[index],
            reorderIndex: _canReorder ? index : null,
          ),
        ),
        // 重排回调在搜索为空时把完整未完成队列写回本机，避免局部搜索导致顺序意外变化。
        onReorderItem: _reorderActiveEntries,
      ),
    );
  }

  /// 创建标题、搜索和刷新入口，并把完整任务管理留在一个独立页面中。
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                key: const Key('learning-list-search-field'),
                controller: _searchController,
                autofocus: true,
                onChanged: _updateQuery,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: '搜索视频、UP 主或分 P',
                  filled: true,
                  fillColor: Theme.of(context).scaffoldBackgroundColor,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              )
            : const Text('学习清单'),
        actions: <Widget>[
          IconButton(
            tooltip: _selecting ? '结束多选' : '多选管理',
            icon: Icon(
              _selecting ? Icons.close_rounded : Icons.checklist_rounded,
            ),
            onPressed: () => setState(() {
              _selecting = !_selecting;
              _selected.clear();
              _selectionAnchor = null;
            }),
          ),
          IconButton(
            key: const Key('search-learning-list'),
            // 搜索按钮函数在标题和本机搜索输入框之间切换，不读取网络数据。
            onPressed: _searching ? _closeSearch : _openSearch,
            icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded),
            tooltip: _searching ? '关闭搜索' : '搜索学习清单',
          ),
          PopupMenuButton<bool>(
            key: const Key('learning-list-sort-menu'),
            tooltip: '学习清单排序：${_newestFirst ? '最近加入优先' : '手动顺序'}',
            enabled: !_sortSaving && !_reordering,
            icon: Icon(
              _newestFirst ? Icons.sort_by_alpha_rounded : Icons.sort_rounded,
            ),
            onSelected: _setNewestFirst,
            itemBuilder: (BuildContext context) => <PopupMenuEntry<bool>>[
              CheckedPopupMenuItem<bool>(
                value: false,
                checked: !_newestFirst,
                child: const Text('手动顺序'),
              ),
              CheckedPopupMenuItem<bool>(
                value: true,
                checked: _newestFirst,
                child: const Text('最近加入优先'),
              ),
            ],
          ),
          IconButton(
            key: const Key('reload-learning-list'),
            // 刷新按钮函数重新读取本机数据，不会访问网络。
            onPressed: _loading || _reordering
                ? null
                : () => unawaited(_reloadEntries()),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: '刷新学习清单',
          ),
        ],
      ),
      body: AdaptivePageFrame(maxWidth: 1180, child: _buildBody()),
    );
  }
}
