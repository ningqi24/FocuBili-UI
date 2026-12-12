import 'package:flutter/material.dart';

/// 设计令牌：间距、圆角、动效时长与曲线、层级阴影。
///
/// 所有数值集中在这里，页面只引用令牌而不是写死数字。这样改一次节奏，
/// 全站跟着走；也让「这个间距为什么是 12」变成可回答的问题。
abstract final class AppSpacing {
  /// 2px：极紧，用于图标与文字之间。
  static const double xxs = 2;

  /// 4px：紧凑，用于同行元素。
  static const double xs = 4;

  /// 8px：小间距，用于行内分组。
  static const double sm = 8;

  /// 12px：默认间距，卡片内部与列表项之间。
  static const double md = 12;

  /// 16px：页面横向留白与区块之间。
  static const double lg = 16;

  /// 24px：大区块之间。
  static const double xl = 24;

  /// 32px：页面级留白。
  static const double xxl = 32;

  /// 页面左右默认内边距。
  static const EdgeInsets page = EdgeInsets.symmetric(horizontal: lg);

  /// 卡片内边距：内容型。
  static const EdgeInsets cardContent = EdgeInsets.all(md);

  /// 卡片内边距：宽松型，用于主视觉卡片。
  static const EdgeInsets cardRoomy = EdgeInsets.all(lg);
}

/// 圆角令牌。
abstract final class AppRadius {
  /// 6px：小徽标、标签。
  static const double xs = 6;

  /// 10px：输入框、小控件。
  static const double sm = 10;

  /// 14px：按钮、列表项。
  static const double md = 14;

  /// 22px：卡片默认圆角。
  static const double card = 22;

  /// 24px：面板、底部弹层。
  static const double panel = 24;

  /// 999px：胶囊。
  static const double pill = 999;

  static BorderRadius get xsAll => BorderRadius.circular(xs);
  static BorderRadius get smAll => BorderRadius.circular(sm);
  static BorderRadius get mdAll => BorderRadius.circular(md);
  static BorderRadius get cardAll => BorderRadius.circular(card);
  static BorderRadius get panelAll => BorderRadius.circular(panel);
  static BorderRadius get pillAll => BorderRadius.circular(pill);
}

/// 动效时长令牌。
///
/// 三档节奏：快速反馈（120ms）、常规过渡（200ms）、强调转场（320ms）。
abstract final class AppDuration {
  /// 120ms：按压、悬停等即时反馈。
  static const Duration fast = Duration(milliseconds: 120);

  /// 200ms：常规状态切换。
  static const Duration normal = Duration(milliseconds: 200);

  /// 320ms：页面转场与强调动效。
  static const Duration slow = Duration(milliseconds: 320);

  /// 1200ms：骨架屏一轮呼吸。
  static const Duration breathe = Duration(milliseconds: 1200);
}

/// 动效曲线令牌。
abstract final class AppCurves {
  /// 标准减速：进入界面用。
  static const Curve standard = Curves.easeOutCubic;

  /// 强调曲线：起止都缓，中段快，用于转场。
  static const Curve emphasized = Curves.easeInOutCubic;

  /// 轻回弹：只用于小元素的出现，幅度极克制。
  static const Curve gentleSpring = Cubic(0.34, 1.32, 0.64, 1);

  /// 标准加速：退出界面用。
  static const Curve exit = Curves.easeInCubic;
}

/// 层级语义：把「阴影」变成可命名的三档，而不是随手调数值。
///
/// flat 无阴影、raised 轻微、floating 明显。深色模式下阴影无效，
/// 因此改用更亮的描边来体现层级。
abstract final class AppElevation {
  /// 贴合背景，仅靠描边区分，用于列表内嵌卡片。
  static List<BoxShadow> flat(Brightness brightness) => const <BoxShadow>[];

  /// 轻微抬升，默认卡片。
  static List<BoxShadow> raised(Brightness brightness) {
    final bool isLight = brightness == Brightness.light;
    return <BoxShadow>[
      BoxShadow(
        color: const Color(0xFF1A1A20).withValues(alpha: isLight ? 0.05 : 0.30),
        blurRadius: 8,
        offset: const Offset(0, 2),
      ),
    ];
  }

  /// 明显悬浮，用于弹层与主视觉卡片。
  static List<BoxShadow> floating(Brightness brightness) {
    final bool isLight = brightness == Brightness.light;
    return <BoxShadow>[
      BoxShadow(
        color: const Color(0xFF1A1A20).withValues(alpha: isLight ? 0.04 : 0.28),
        blurRadius: 2,
        offset: const Offset(0, 1),
      ),
      BoxShadow(
        color: const Color(0xFF1A1A20).withValues(alpha: isLight ? 0.08 : 0.38),
        blurRadius: 20,
        offset: const Offset(0, 8),
      ),
    ];
  }
}
