import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'package:focubili/models/dashboard_layout.dart';
import 'package:focubili/services/dashboard_layout_service.dart';

import '../../theme/tokens.dart';
import '../ui/app_fade_in.dart';

export 'package:focubili/models/dashboard_layout.dart'
    show DashboardCardDefinition;

part 'editable_card_tile.dart';

/// 保存某次页面身份的成功布局，页面销毁后提交链仍可继续更新快照。
class _DashboardCommitState {
  /// 将已加载布局作为后续串行操作的起点。
  _DashboardCommitState(this.layout);

  DashboardLayout layout;
}

/// 在父页面的滚动区域中管理卡片；本组件不创建嵌套滚动视图。
class EditableCardBoard extends StatefulWidget {
  /// 指定页面独立编号、稳定卡片定义和可选的外层滚动控制器。
  const EditableCardBoard({
    super.key,
    required this.storageId,
    required this.items,
    this.service,
    this.scrollController,
    this.onEditingChanged,
    this.onCloseRequested,
    this.onLayoutChanged,
    this.initialEditing = false,
    this.columnCount,
    this.spacing = 16,
  }) : assert(columnCount == null || columnCount > 0),
       assert(spacing >= 0);

  final String storageId;
  final List<DashboardCardDefinition> items;
  final DashboardLayoutService? service;
  final ScrollController? scrollController;
  final ValueChanged<bool>? onEditingChanged;

  /// 宿主可选的关闭操作，只在编辑时显示，并等待布局保存完成。
  final VoidCallback? onCloseRequested;

  /// 布局保存成功后通知宿主，便于持久化或刷新其他视图。
  final ValueChanged<DashboardLayout>? onLayoutChanged;

  /// 首次构建是否直接进入编辑态（例如从设置页跳转而来）。
  final bool initialEditing;

  /// 不指定时按宽度自动选择一至三列；全宽卡片始终独占一行。
  final int? columnCount;
  final double spacing;

  /// 创建维护布局、编辑状态和边缘滚动的状态对象。
  @override
  State<EditableCardBoard> createState() => _EditableCardBoardState();
}

class _EditableCardBoardState extends State<EditableCardBoard>
    with SingleTickerProviderStateMixin {
  late DashboardLayoutService _service;
  late AnimationController _wiggle;
  DashboardLayout _layout = DashboardLayout(order: const []);
  late _DashboardCommitState _commitState;
  final Set<String> _hiding = {};
  final GlobalKey _footerKey = GlobalKey();
  final GlobalKey _boardKey = GlobalKey();
  final Map<String, GlobalKey> _cardKeys = {};
  int _footerVisibilityRevision = 0;
  static final Map<String, Future<void>> _pendingWrites = {};
  DashboardLayout? _dragLayout;
  DashboardLayout? _pendingDropLayout;
  int _pendingDropRevision = 0;
  Future<void> _operations = Future.value();
  Timer? _edgeTimer;
  Offset? _pointer;
  String? _dragging;
  String? _hoverTarget;
  bool _editing = false;

  /// 从宿主配置初始化编辑态，仅在首帧前调用一次。
  bool _loading = true;
  bool _finishing = false;
  int _generation = 0;

  /// 去除错误登记和重复身份，始终采用同一编号的首个定义。
  List<DashboardCardDefinition> get _cards {
    final seen = <String>{};
    return widget.items
        .where((card) => card.id.trim().isNotEmpty && seen.add(card.id))
        .toList();
  }

  /// 初始化独立存储和统一动画时钟，再读取本机布局。
  @override
  void initState() {
    super.initState();
    // 首帧就用登记表顺序渲染，避免异步读取布局期间整块卡片缺失。
    _editing = widget.initialEditing;
    // 首帧就用登记表顺序渲染，避免异步读取布局期间整块卡片缺失。
    _layout = DashboardLayout(order: const <String>[]).reconcile(_cards);
    _service = widget.service ?? DashboardLayoutService();
    _wiggle = AnimationController(vsync: this);
    _load();
  }

  /// 根据系统减少动画偏好开启或暂停编辑抖动。
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _wiggle.duration = context.tokens.motion.cardWiggle;
    _syncAnimation();
  }

  /// 页面身份变化时重读配置，条件卡变化时只重新协调登记表。
  @override
  void didUpdateWidget(covariant EditableCardBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.storageId != widget.storageId ||
        oldWidget.service != widget.service) {
      _service = widget.service ?? DashboardLayoutService();
      _stopDrag();
      _loading = true;
      _load();
    } else {
      _layout = _layout.reconcile(_cards);
      _dragLayout = _dragLayout?.reconcile(_cards);
      _pendingDropLayout = _pendingDropLayout?.reconcile(_cards);
    }
  }

  /// 只让当前页面的最新读取结果生效，损坏配置由服务安全恢复。
  Future<void> _load() async {
    _pendingDropRevision++;
    _pendingDropLayout = null;
    final generation = ++_generation;
    final storageId = widget.storageId;
    final service = _service;
    final cards = _cards;
    final commitState = _DashboardCommitState(_layout);
    _commitState = commitState;
    _hiding.clear();
    try {
      await _pendingWrites[storageId];
      final layout = await service.load(storageId, cards);
      if (!mounted || generation != _generation) return;
      setState(() {
        _layout = layout.reconcile(_cards);
        commitState.layout = _layout;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _layout = DashboardLayout(order: const []).reconcile(_cards);
        commitState.layout = _layout;
        _loading = false;
      });
      _showError('暂时无法读取卡片布局');
    }
  }

  /// 保存失败时给出短提示，保持最后成功的可见顺序和隐藏状态。
  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(SnackBar(content: Text(message)));
  }

  /// 点击即登记串行操作，销毁后继续落盘，后续操作沿用最后成功快照。
  Future<bool> _commit(DashboardLayout Function(DashboardLayout) change) {
    final result = Completer<bool>();
    final generation = _generation;
    final storageId = widget.storageId;
    final service = _service;
    final cards = _cards;
    final commitState = _commitState;
    _operations = _operations.then((_) async {
      try {
        final next = change(commitState.layout).reconcile(cards);
        await service.save(storageId, next);
        commitState.layout = next;
        if (mounted && generation == _generation) {
          setState(() => _layout = next.reconcile(_cards));
          widget.onLayoutChanged?.call(_layout);
        }
        result.complete(true);
      } catch (_) {
        if (mounted && generation == _generation) {
          _showError('卡片布局保存失败，请重试');
        }
        result.complete(false);
      }
    });
    final pending = _operations;
    _pendingWrites[storageId] = pending;
    pending.whenComplete(() {
      if (identical(_pendingWrites[storageId], pending)) {
        _pendingWrites.remove(storageId);
      }
    });
    return result.future;
  }

  /// 通知页面暂停或恢复吸附，并启动符合系统偏好的动画。
  void _setEditing(bool value) {
    if (_editing == value) return;
    _keepFooterVisibleAfterLayout();
    setState(() => _editing = value);
    if (!value) _stopDrag();
    _syncAnimation();
    widget.onEditingChanged?.call(value);
  }

  /// 仅在切换前工具区可见时，布局后由它的直接父滚动区域校正一次可见性。
  void _keepFooterVisibleAfterLayout() {
    final revision = ++_footerVisibilityRevision;
    final footerContext = _footerKey.currentContext;
    if (footerContext == null) return;
    final scrollable = Scrollable.maybeOf(footerContext);
    final footer = footerContext.findRenderObject();
    final viewport = scrollable?.context.findRenderObject();
    if (scrollable == null || footer is! RenderBox || viewport is! RenderBox) {
      return;
    }
    final footerRect = footer.localToGlobal(Offset.zero) & footer.size;
    final viewportRect = viewport.localToGlobal(Offset.zero) & viewport.size;
    if (!footerRect.overlaps(viewportRect)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          revision != _footerVisibilityRevision ||
          _dragging != null) {
        return;
      }
      final target = _footerKey.currentContext?.findRenderObject();
      if (target == null || !target.attached || !scrollable.mounted) return;
      scrollable.position.ensureVisible(
        target,
        alignment: 1,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: context.motionDuration(context.tokens.motion.cardShift),
        curve: context.motionCurve(context.tokens.motion.easeOut),
      );
    });
  }

  /// 所有卡片共享时钟，但按稳定编号采用不同抖动相位。
  void _syncAnimation() {
    if (_editing && !MediaQuery.disableAnimationsOf(context)) {
      if (!_wiggle.isAnimating) _wiggle.repeat();
    } else {
      _wiggle.stop();
      _wiggle.value = 0;
    }
  }

  /// 完成前等待已点击的保存动作，防止快速离开造成操作遗漏。
  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    Future<void> pending;
    do {
      pending = _operations;
      await pending;
    } while (!identical(pending, _operations));
    if (!mounted) return;
    setState(() => _finishing = false);
    _setEditing(false);
  }

  /// 弹出输入框修改分组标题；空标题不提交。
  Future<void> _renameSection(DashboardSection section) async {
    final String? title = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        // controller 必须活到对话框完全退场，提前 dispose 会让内部 TextField
        // 在退场动画里访问已释放的 controller，触发 framework 断言。
        final TextEditingController controller = TextEditingController(
          text: section.title,
        );
        return AlertDialog(
          title: const Text('修改分组标题'),
          content: TextField(
            key: const Key('dashboard-section-title-field'),
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(hintText: '分组标题'),
            onSubmitted: (String value) =>
                Navigator.of(dialogContext).pop(value),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('取消'),
            ),
            FilledButton(
              key: const Key('dashboard-section-title-confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(controller.text),
              child: const Text('保存'),
            ),
          ],
        );
      },
    );
    final String trimmed = (title ?? '').trim();
    if (!mounted || trimmed.isEmpty || trimmed == section.title) return;
    await _commit((layout) => layout.renameSection(section.id, trimmed));
  }

  /// 切换分组标题是否显示；卡片不受影响。
  Future<void> _toggleSectionEnabled(DashboardSection section) async {
    await _commit(
      (layout) => layout.setSectionEnabled(section.id, !section.enabled),
    );
  }

  /// 整组收起或展开。
  Future<void> _toggleSectionHidden(DashboardSection section) async {
    await _commit(
      (layout) => layout.setSectionHidden(section.id, !section.hidden),
    );
  }

  /// 当前分组在布局里的序号；不存在时返回 -1。
  int _sectionIndex(DashboardSection section) {
    final ids = <String>[for (final item in _layout.sections) item.id];
    return ids.indexOf(section.id);
  }

  /// 把分组上移或下移一位；到边界时不动。
  Future<void> _moveSectionStep(DashboardSection section, int step) async {
    await _commit((layout) {
      final ids = <String>[for (final s in layout.sections) s.id];
      final int index = ids.indexOf(section.id);
      final int targetIndex = index + step;
      if (index < 0 || targetIndex < 0 || targetIndex >= ids.length) {
        return layout;
      }
      return layout.moveSection(section.id, ids[targetIndex], after: step > 0);
    });
  }

  /// 点击即排入隐藏写入，成功保存后仍保留散片动画的原始占位。
  Future<bool> _hide(String id) {
    final cards = _cards;
    setState(() => _hiding.add(id));
    return _commit((layout) => layout.setHidden(id, true, cards));
  }

  /// 散片结束后撤掉占位，写入失败则自然恢复最后成功的卡片布局。
  void _finishHide(String id, int generation) {
    if (!mounted || generation != _generation) return;
    setState(() => _hiding.remove(id));
  }

  /// 无障碍按钮按可见顺序移动一格，条件不可用卡片仍保留编号。
  Future<bool> _moveStep(String id, int step) {
    final cards = _cards;
    return _commit((layout) {
      final visible = layout.visibleCards(cards);
      final current = visible.indexWhere((card) => card.id == id);
      final target = current + step;
      if (current < 0 || target < 0 || target >= visible.length) return layout;
      return layout.move(id, visible[target].id, after: step > 0);
    });
  }

  /// 弹窗按屏幕可用高度限制列表，点击加号立即保存并刷新列表。
  Future<void> _showAddCards() async {
    final pending = <String>{};
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, rebuildDialog) {
          final hidden = _cards
              .where((card) => _layout.hidden.contains(card.id))
              .toList();
          return AlertDialog(
            title: const Text('添加卡片'),
            content: SizedBox(
              width: 380,
              height: math.min(
                MediaQuery.sizeOf(context).height * .5,
                math.max(80.0, hidden.length * 64.0),
              ),
              child: hidden.isEmpty
                  ? const Center(child: Text('所有卡片都已添加'))
                  : ListView.builder(
                      itemCount: hidden.length,
                      itemBuilder: (context, index) {
                        final card = hidden[index];
                        return ListTile(
                          leading: Icon(card.icon),
                          title: Text(card.title),
                          subtitle: card.available
                              ? null
                              : const Text('添加后在条件满足时显示'),
                          trailing: IconButton(
                            key: ValueKey('dashboard-add-${card.id}'),
                            tooltip: '添加${card.title}',
                            onPressed: pending.contains(card.id)
                                ? null
                                : () async {
                                    final cards = _cards;
                                    rebuildDialog(() => pending.add(card.id));
                                    await _commit(
                                      (layout) =>
                                          layout.addLast(card.id, cards),
                                    );
                                    if (dialogContext.mounted) {
                                      rebuildDialog(
                                        () => pending.remove(card.id),
                                      );
                                    }
                                  },
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        );
                      },
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('关闭'),
              ),
            ],
          );
        },
      ),
    );
  }

  /// 恢复登记顺序和全部卡片的默认显示状态，成功后保持底部工具可见。
  Future<void> _restoreDefaultLayout() async {
    final cards = _cards;
    final saved = await _commit(
      (_) => DashboardLayout(order: const []).reconcile(cards),
    );
    if (!mounted || !saved) return;
    _keepFooterVisibleAfterLayout();
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: const Text('已恢复默认布局'),
        duration: context.tokens.motion.snackBarShort,
        persist: false,
      ),
    );
  }

  /// 拖动开始时建立临时预览；实际布局仅在放置并保存成功后更新。
  void _startDrag(String id) {
    setState(() {
      _dragging = id;
      _hoverTarget = null;
      _dragLayout = _pendingDropLayout ?? _layout;
    });
    _edgeTimer?.cancel();
    _edgeTimer = Timer.periodic(
      const Duration(milliseconds: 16), // token-allow: 逻辑时长，拖动边缘自动滚动 60fps 轮询
      (_) => _scrollAtEdge(),
    );
  }

  /// 记录真实指针位置，让自动滚动不依赖拖动截图的锚点。
  void _updateDrag(DragUpdateDetails details) {
    _pointer = details.globalPosition;
    _previewPointer(details.globalPosition);
  }

  /// 使用外层视口的位置和边界，在指针靠近上下边缘时持续滚动。
  void _scrollAtEdge() {
    if (!mounted || _pointer == null || _dragging == null) return;
    final controller = widget.scrollController;
    final position = controller != null && controller.hasClients
        ? controller.position
        : Scrollable.maybeOf(context)?.position;
    if (position == null || !position.hasContentDimensions) return;
    final render = position.context.notificationContext?.findRenderObject();
    if (render is! RenderBox || !render.hasSize) return;
    final top = render.localToGlobal(Offset.zero).dy;
    final bottom = top + render.size.height;
    const zone = 72.0;
    final y = _pointer!.dy;
    final speed = y < top + zone
        ? -12 * ((top + zone - y) / zone).clamp(0.0, 1.0)
        : y > bottom - zone
        ? 12 * ((y - bottom + zone) / zone).clamp(0.0, 1.0)
        : 0.0;
    if (speed == 0) return;
    final next = (position.pixels + speed).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (next != position.pixels) {
      position.jumpTo(next);
      _previewPointer(_pointer!);
    }
  }

  /// 使用指针而非反馈卡片左上角命中整个棋盘，卡片间隙也能插入。
  void _previewPointer(Offset point) {
    final id = _dragging;
    if (id == null || _dragLayout == null) return;
    Rect? rectFor(String cardId) {
      final render = _cardKeys[cardId]?.currentContext?.findRenderObject();
      if (render is! RenderBox || !render.hasSize) return null;
      return render.localToGlobal(Offset.zero) & render.size;
    }

    // 重排后指针通常落在新占位中，保留该插入位置以防来回抖动。
    if (rectFor(id)?.contains(point) == true) return;
    String? closest;
    Rect? targetRect;
    var distance = double.infinity;
    for (final card in _dragLayout!.visibleCards(_cards)) {
      if (card.id == id) continue;
      final rect = rectFor(card.id);
      if (rect == null) continue;
      final dx = math.max(
        rect.left - point.dx,
        math.max(0.0, point.dx - rect.right),
      );
      final dy = math.max(
        rect.top - point.dy,
        math.max(0.0, point.dy - rect.bottom),
      );
      final next = dx * dx + dy * dy;
      if (next < distance) {
        distance = next;
        closest = card.id;
        targetRect = rect;
      }
    }
    if (closest == null || targetRect == null) return;
    final rect = targetRect;
    final after = point.dy >= rect.bottom
        ? true
        : point.dy <= rect.top
        ? false
        : point.dx < rect.left
        ? false
        : point.dx > rect.right
        ? true
        : (point.dy - rect.center.dy).abs() < rect.height * .18
        ? _dragLayout!.order.indexOf(id) < _dragLayout!.order.indexOf(closest)
        : point.dy > rect.center.dy;
    final slot = '$closest:$after';
    if (_hoverTarget == slot) return;
    _hoverTarget = slot;
    final moved = _dragLayout!.move(id, closest, after: after);
    // 预览时同步目标位置所属的分组，让用户在拖动过程中就能看到归属变化。
    final String? targetSection = _layout.cardSection[closest];
    final next = moved.cardSection[id] == targetSection
        ? moved
        : moved.reassign(id, targetSection);
    if (!listEquals(next.order, _dragLayout!.order) ||
        next.cardSection[id] != _dragLayout!.cardSection[id]) {
      setState(() => _dragLayout = next);
    }
  }

  /// 进入另一张卡片时按可见顺序预览插入，允许跨列和跨行移动。
  /// 将当前拖动预览提交一次，写入失败自动恢复最后保存的布局。
  /// 提交拖动结果；跨分组时先询问用户是否改变归属（方案 B）。
  Future<void> _acceptDrop(DragTargetDetails<String> details) async {
    final preview = _dragLayout;
    if (preview == null) return;
    final String id = details.data;
    final String? fromSection = _layout.cardSection[id];
    final String? toSection = preview.cardSection[id];
    // 只在真正改变了归属且两个分组都存在时询问，普通组内排序不打扰用户。
    final bool needsConfirm =
        fromSection != toSection &&
        toSection != null &&
        _layout.sectionOf(toSection) != null;
    if (needsConfirm) {
      final DashboardSection? target = _layout.sectionOf(toSection);
      final String? sourceTitle = fromSection == null
          ? null
          : _layout.sectionOf(fromSection)?.title;
      final bool? move = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          title: const Text('移动到这个分组？'),
          content: Text(
            sourceTitle == null
                ? '把这张卡片移动到「${target?.title ?? ''}」？'
                : '把这张卡片从「$sourceTitle」移动到「${target?.title ?? ''}」？',
          ),
          actions: <Widget>[
            TextButton(
              key: const Key('dashboard-cross-section-cancel'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              key: const Key('dashboard-cross-section-confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('移动'),
            ),
          ],
        ),
      );
      if (move != true) {
        // 用户取消：放弃预览顺序，恢复原布局。
        _stopDrag();
        if (mounted) setState(() {});
        return;
      }
    }
    final revision = ++_pendingDropRevision;
    _pendingDropLayout = preview;
    final saved = _commit((layout) {
      final moved = DashboardLayout(
        order: preview.order,
        hidden: layout.hidden,
        sections: layout.sections,
        cardSection: layout.cardSection,
      );
      // 确认跨组后把归属写进新分组，否则保持原归属。
      return needsConfirm ? moved.reassign(id, toSection) : moved;
    });
    _stopDrag();
    saved.whenComplete(() {
      if (mounted && revision == _pendingDropRevision) {
        setState(() => _pendingDropLayout = null);
      }
    });
  }

  /// 拖动结束或取消时释放边缘定时器及临时预览。
  void _stopDrag() {
    _edgeTimer?.cancel();
    _edgeTimer = null;
    _pointer = null;
    if (!mounted) return;
    setState(() {
      _dragging = null;
      _hoverTarget = null;
      _dragLayout = null;
    });
  }

  /// 构建响应式卡片和始终可达的底部自定义操作。
  @override
  Widget build(BuildContext context) {
    final generation = _generation;
    final displayLayout = _dragLayout ?? _pendingDropLayout ?? _layout;
    // 保留分组信息：否则标题与归属会在每次重建时丢失。
    final visible = DashboardLayout(
      order: displayLayout.order,
      hidden: _layout.hidden.difference(_hiding),
      sections: displayLayout.sections,
      cardSection: displayLayout.cardSection,
    ).visibleCardsInOrder(_cards, includeFoldedSections: _editing);
    final desktop = switch (defaultTargetPlatform) {
      TargetPlatform.windows ||
      TargetPlatform.linux ||
      TargetPlatform.macOS => true,
      _ => false,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(16),
            child: LinearProgressIndicator(),
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns =
                widget.columnCount ??
                (constraints.maxWidth >= 1100
                    ? 3
                    : constraints.maxWidth >= 720
                    ? 2
                    : 1);
            final width = math.max(
              1.0,
              (constraints.maxWidth - widget.spacing * (columns - 1)) / columns,
            );
            // 分组是独立实体：先按分组顺序输出标题与卡片，未归属的排在最后。
            final children = <Widget>[];
            // 用集合记录已输出的分组：卡片顺序里同组不一定连续，
            // 只比较上一张会让同一标题重复出现并触发 duplicate key。
            final Set<String> emittedSections = <String>{};
            for (final card in visible) {
              final DashboardSection? section = displayLayout.sectionOfCard(
                card.id,
              );
              // 编辑态始终画出标题，否则停用或收起后就没有入口能改回来。
              // 非编辑态只在分组启用且可见时显示标题。
              if (section != null &&
                  emittedSections.add(section.id) &&
                  (_editing || (section.enabled && !section.hidden))) {
                children.add(
                  SizedBox(
                    key: ValueKey('dashboard-section-${section.id}'),
                    width: constraints.maxWidth,
                    child: _BoardSectionLabel(
                      section: section,
                      editing: _editing,
                      onRename: () => unawaited(_renameSection(section)),
                      onToggleEnabled: () =>
                          unawaited(_toggleSectionEnabled(section)),
                      onToggleHidden: () =>
                          unawaited(_toggleSectionHidden(section)),
                      // 首位不能再上移，末位不能再下移。
                      onMoveUp: _sectionIndex(section) > 0
                          ? () => unawaited(_moveSectionStep(section, -1))
                          : null,
                      onMoveDown:
                          _sectionIndex(section) >= 0 &&
                              _sectionIndex(section) <
                                  displayLayout.sections.length - 1
                          ? () => unawaited(_moveSectionStep(section, 1))
                          : null,
                    ),
                  ),
                );
              }
              // 编辑态下被收起的分组只保留标题；非编辑态这些卡片已被过滤掉。
              if (section != null && section.hidden && _editing) {
                continue;
              }
              children.add(
                SizedBox(
                  key: ValueKey('dashboard-card-${card.id}'),
                  width: card.fullWidth ? constraints.maxWidth : width,
                  // 卡片首次出现时依次淡入上移；编辑态与拖动中不做，
                  // 否则重排会伴随多余的淡入。
                  child: AppStaggeredFadeIn(
                    index: children.length,
                    child: _DashboardCardPlacement(
                      key: _cardKeys.putIfAbsent(card.id, () => GlobalKey()),
                      boardKey: _boardKey,
                      animate: _dragging != null,
                      child: _EditableCardTile(
                        key: ValueKey(card.id),
                        card: card,
                        editing: _editing,
                        desktop: desktop,
                        wiggle: _wiggle,
                        dragging: _dragging == card.id,
                        width: card.fullWidth ? constraints.maxWidth : width,
                        onHide: () => _hide(card.id),
                        onRemovalFinished: () =>
                            _finishHide(card.id, generation),
                        onMove: (step) => _moveStep(card.id, step),
                        onDragStarted: () => _startDrag(card.id),
                        onDragUpdate: _updateDrag,
                        onDragEnd: (_) => _stopDrag(),
                      ),
                    ),
                  ),
                ),
              );
            }
            return DragTarget<String>(
              onWillAcceptWithDetails: (details) =>
                  _editing && _layout.order.contains(details.data),
              onMove: (details) => _previewPointer(_pointer ?? details.offset),
              onAcceptWithDetails: _acceptDrop,
              builder: (context, candidates, rejected) => Wrap(
                key: _boardKey,
                spacing: widget.spacing,
                runSpacing: widget.spacing,
                children: children,
              ),
            );
          },
        ),
        Padding(
          key: _footerKey,
          padding: const EdgeInsets.only(top: 12, bottom: 8),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            children: _editing
                ? [
                    TextButton.icon(
                      onPressed: _showAddCards,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('添加卡片'),
                    ),
                    TextButton.icon(
                      key: const Key('dashboard-reset-layout'),
                      onPressed: _finishing ? null : _restoreDefaultLayout,
                      icon: const Icon(Icons.restore_rounded, size: 18),
                      label: const Text('恢复默认布局'),
                    ),
                    TextButton(
                      onPressed: _finishing ? null : _finish,
                      child: const Text('完成'),
                    ),
                  ]
                : [
                    TextButton.icon(
                      onPressed: _loading ? null : () => _setEditing(true),
                      icon: const Icon(Icons.tune, size: 16),
                      label: const Text('自定义'),
                    ),
                  ],
          ),
        ),
      ],
    );
  }

  /// 页面退出时关闭拖动与动画资源，并通知父页结束编辑状态。
  @override
  void dispose() {
    _generation++;
    _edgeTimer?.cancel();
    _wiggle.dispose();
    super.dispose();
  }
}

/// 独立整行的分组标题，与上下卡片留出间距，不再骑在卡片内部或贴边。
/// 编辑态下可改名、切换停用、整组收起。
class _BoardSectionLabel extends StatelessWidget {
  const _BoardSectionLabel({
    required this.section,
    this.editing = false,
    this.onRename,
    this.onToggleEnabled,
    this.onToggleHidden,
    this.onMoveUp,
    this.onMoveDown,
  });

  final DashboardSection section;
  final bool editing;
  final VoidCallback? onRename;
  final VoidCallback? onToggleEnabled;
  final VoidCallback? onToggleHidden;

  /// 把整个分组上移/下移一位；为空表示已到边界或不可移动。
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  /// 构建标题行；非编辑态只显示文字，保持原有视觉。
  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    // 停用或收起时标题变淡，让用户一眼看出状态而不是以为标题丢了。
    final bool dimmed = !section.enabled || section.hidden;
    final Widget title = Text(
      section.title,
      style: theme.textTheme.labelSmall?.copyWith(
        color: dimmed
            ? theme.colorScheme.onSurfaceVariant.withValues(
                alpha: context.tokens.opacity.sectionTitleDim,
              )
            : theme.colorScheme.onSurfaceVariant,
        fontWeight: FontWeight.w600,
        decoration: section.hidden ? TextDecoration.lineThrough : null,
      ),
    );
    if (!editing) {
      return Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 2),
        child: title,
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 2),
      child: Row(
        children: <Widget>[
          Expanded(
            child: InkWell(
              key: ValueKey('dashboard-section-rename-${section.id}'),
              onTap: onRename,
              borderRadius: context.tokens.radii.xs,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: title,
              ),
            ),
          ),
          IconButton(
            key: ValueKey('dashboard-section-up-${section.id}'),
            tooltip: '上移分组',
            visualDensity: VisualDensity.compact,
            iconSize: 16,
            onPressed: onMoveUp,
            icon: const Icon(Icons.keyboard_arrow_up_rounded),
          ),
          IconButton(
            key: ValueKey('dashboard-section-down-${section.id}'),
            tooltip: '下移分组',
            visualDensity: VisualDensity.compact,
            iconSize: 16,
            onPressed: onMoveDown,
            icon: const Icon(Icons.keyboard_arrow_down_rounded),
          ),
          IconButton(
            key: ValueKey('dashboard-section-enabled-${section.id}'),
            tooltip: section.enabled ? '隐藏小标题' : '显示小标题',
            visualDensity: VisualDensity.compact,
            iconSize: 16,
            onPressed: onToggleEnabled,
            icon: Icon(
              section.enabled ? Icons.title_rounded : Icons.title_outlined,
            ),
          ),
          IconButton(
            key: ValueKey('dashboard-section-hidden-${section.id}'),
            tooltip: section.hidden ? '展开分组' : '收起分组',
            visualDensity: VisualDensity.compact,
            iconSize: 16,
            onPressed: onToggleHidden,
            icon: Icon(
              section.hidden
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
          ),
        ],
      ),
    );
  }
}
