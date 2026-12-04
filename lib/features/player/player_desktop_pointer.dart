part of 'player_page.dart';

/// 桌面指针边缘：上下控制栏所在位置。
enum _DesktopControlsEdge { top, bottom }

/// 桌面鼠标在画面上的控制栏显示与时间轴悬停预览。
///
/// 用 mixin 而不是 extension，因为这里需要持有指针状态字段。
mixin _PlayerDesktopPointer
    on
        State<PlayerPage>,
        _PlayerViewportCoordinator,
        _PlayerControlsCoordinator {
  /// 现有控制栏的定位 key：底部为渐进淡出栏，顶部为播放器顶栏。
  static const Key _desktopBottomBarKey = Key('bottom-player-bar');
  static const Key _desktopTopBarKey = Key('player-top-bar');

  /// 指针当前停在哪个控制栏上；为空表示在画面区域移动。
  _DesktopControlsEdge? _desktopPointerEdge;

  /// 悬停在控制栏上时固定显示，不启动自动隐藏。
  bool _desktopControlsHover = false;

  /// 时间轴悬停预览的位置信息；为空表示未悬停。
  ({double progress, double x, double width, int source})?
  _desktopTimelineHover;

  /// 控制栏是否可用（桌面且未锁定）。
  bool get _desktopControlsAvailable =>
      _appPlatform.isDesktop && !_controlsLocked;

  /// 在播放器子树中按 key 查找元素上下文，用于读取控制栏真实边界。
  BuildContext? _findContextForKey(Key key) {
    BuildContext? found;
    void visit(Element element) {
      if (found != null) return;
      if (element.widget.key == key) {
        found = element;
        return;
      }
      element.visitChildren(visit);
    }

    (context as Element).visitChildren(visit);
    return found;
  }

  /// 用指针位置判断是否落在某个控制栏内。
  _DesktopControlsEdge? _desktopControlsEdgeAt(Offset globalPosition) {
    if (!_desktopControlsAvailable) return null;
    bool contains(Key key) {
      final BuildContext? target = _findContextForKey(key);
      if (target == null || !target.mounted) return false;
      final RenderObject? box = target.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) return false;
      return (Offset.zero & box.size).contains(
        box.globalToLocal(globalPosition),
      );
    }

    if (contains(_desktopBottomBarKey)) return _DesktopControlsEdge.bottom;
    if (contains(_desktopTopBarKey)) return _DesktopControlsEdge.top;
    return null;
  }

  /// 记录当前边缘；状态未变化时不触发重建。
  void _recordDesktopPointerEdge(_DesktopControlsEdge? edge) {
    if (_desktopPointerEdge == edge) return;
    _desktopPointerEdge = edge;
  }

  /// 根据边缘状态决定是否固定控制栏；只有已显示时才会固定。
  void _holdDesktopControlsOnEdge({required bool mayReveal}) {
    _setDesktopControlsHover(
      _desktopPointerEdge != null && (mayReveal || _showControls),
    );
  }

  /// 固定时取消自动隐藏，离开后恢复计时。
  void _setDesktopControlsHover(bool hovering) {
    if (!mounted || _desktopControlsHover == hovering) return;
    _desktopControlsHover = hovering;
    if (hovering) {
      _showPlayerControls();
    } else {
      _restartControlsAutoHideTimer();
    }
  }

  /// 时间轴悬停预览；指针离开时清空，避免残留旧帧。
  void _setDesktopTimelineHover(
    ({double progress, double x, double width, int source})? hover,
  ) {
    if (!mounted || _desktopTimelineHover == hover) return;
    setState(() => _desktopTimelineHover = hover);
  }

  /// 桌面下给播放器包一层指针监听，保留原有鼠标指针形状。
  Widget _wrapDesktopPointerRegion(Widget child) {
    // 非桌面也要保留同名 MouseRegion，测试与无障碍依赖这个 key。
    return MouseRegion(
      key: const Key('player-mouse-region'),
      cursor: _appPlatform.isDesktop ? _playerMouseCursor : MouseCursor.defer,
      // 非桌面不接管悬停行为。
      onExit: !_appPlatform.isDesktop
          ? null
          : (_) {
              _recordDesktopPointerEdge(null);
              _setDesktopControlsHover(false);
              _setDesktopTimelineHover(null);
            },
      child: Listener(
        onPointerHover: (event) {
          // 布局变化时系统会合成悬停事件，只有真实移动才应唤醒控制栏。
          if (event.kind != PointerDeviceKind.mouse ||
              event.buttons != 0 ||
              event.synthesized ||
              event.delta == Offset.zero) {
            return;
          }
          final edge = _desktopControlsEdgeAt(event.position);
          _recordDesktopPointerEdge(edge);
          _holdDesktopControlsOnEdge(mayReveal: true);
          if (edge == null) {
            // 画面区域的移动只唤醒控制栏，不固定。
            _showPlayerControls();
          }
        },
        onPointerDown: (event) {
          if (event.kind == PointerDeviceKind.mouse) {
            _recordDesktopPointerEdge(_desktopControlsEdgeAt(event.position));
          }
          _setDesktopControlsHover(false);
          _setDesktopTimelineHover(null);
        },
        onPointerUp: (event) {
          if (event.kind != PointerDeviceKind.mouse || event.buttons != 0) {
            return;
          }
          // 静态鼠标在点击后不会再产生悬停事件，这里主动收回可见控制栏。
          _recordDesktopPointerEdge(_desktopControlsEdgeAt(event.position));
          _holdDesktopControlsOnEdge(mayReveal: false);
        },
        child: child,
      ),
    );
  }

  /// 把时间轴上的本地横坐标换算成 0..1 的进度（支持 RTL）。
  double _desktopTimelineProgress(double localX, double width) {
    if (width <= 0) return 0;
    final double fraction = (localX / width).clamp(0.0, 1.0);
    return Directionality.of(context) == TextDirection.rtl
        ? 1 - fraction
        : fraction;
  }

  /// 桌面上指针在时间轴上方移动时记录预览位置，供后续截帧预览使用。
  void _trackDesktopTimelineHover(Offset localPosition, Size trackSize) {
    if (!_appPlatform.isDesktop || trackSize.width <= 0) return;
    _setDesktopTimelineHover((
      progress: _desktopTimelineProgress(localPosition.dx, trackSize.width),
      x: localPosition.dx,
      width: trackSize.width,
      source: _sourceGeneration,
    ));
  }

  /// 清理与桌面指针相关的状态，供页面销毁前调用。
  void _disposeDesktopPointer() {
    _desktopPointerEdge = null;
    _desktopControlsHover = false;
    _desktopTimelineHover = null;
  }
}
