/// 兼容转发层：旧 Token 类名保留为 @Deprecated 别名，数值来自 lib/theme/tokens.dart。
///
/// 新代码请直接使用 `context.tokens`（语义 Token）或 lib/theme/ 下的原始 Token；
/// 这里只保证现有调用点零改动。
library;

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

export '../../theme/tokens.dart';

/// 间距令牌（旧名，保留兼容）。
@Deprecated('改用 context.tokens.spacing 或 AppSpaceRaw。')
abstract final class AppSpacing {
  static const double xxs = AppSpaceRaw.s2;
  static const double xs = AppSpaceRaw.s4;
  static const double sm = AppSpaceRaw.s8;
  static const double md = AppSpaceRaw.s12;
  static const double lg = AppSpaceRaw.s16;
  static const double xl = AppSpaceRaw.s24;
  static const double xxl = AppSpaceRaw.s32;
  static const EdgeInsets page = EdgeInsets.symmetric(horizontal: lg);
  static const EdgeInsets cardContent = EdgeInsets.all(md);
  static const EdgeInsets cardRoomy = EdgeInsets.all(lg);
}

/// 圆角令牌（旧名，保留兼容）。
@Deprecated('改用 context.tokens.radii 或 AppRadiusRaw。')
abstract final class AppRadius {
  static const double xs = AppRadiusRaw.xs;
  static const double sm = AppRadiusRaw.sm;
  static const double md = AppRadiusRaw.md;
  static const double card = AppRadiusRaw.card;
  static const double panel = AppRadiusRaw.panel;
  static const double pill = AppRadiusRaw.pill;
  static BorderRadius get xsAll => BorderRadius.circular(xs);
  static BorderRadius get smAll => BorderRadius.circular(sm);
  static BorderRadius get mdAll => BorderRadius.circular(md);
  static BorderRadius get cardAll => BorderRadius.circular(card);
  static BorderRadius get panelAll => BorderRadius.circular(panel);
  static BorderRadius get pillAll => BorderRadius.circular(pill);
}

/// 动效时长令牌（旧名，保留兼容）。
@Deprecated('改用 context.tokens.motion 或 AppMotionRaw。')
abstract final class AppDuration {
  static const Duration fast = Duration(milliseconds: 120);
  static const Duration normal = Duration(milliseconds: 200);
  static const Duration slow = Duration(milliseconds: 320);
  static const Duration breathe = AppMotionRaw.breathe;
}

/// 动效曲线令牌（旧名，保留兼容）。
@Deprecated('改用 context.tokens.motion 或 AppMotionRaw。')
abstract final class AppCurves {
  static const Curve standard = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeInOutCubic;
  static const Curve gentleSpring = AppMotionRaw.gentleSpring;
  static const Curve exit = Curves.easeInCubic;
}

/// 层级语义（旧名，保留兼容）。
@Deprecated('改用 context.tokens.shadows。')
abstract final class AppElevation {
  static List<BoxShadow> flat(Brightness brightness) => const <BoxShadow>[];
  static List<BoxShadow> raised(Brightness brightness) {
    final bool isLight = brightness == Brightness.light;
    return <BoxShadow>[
      BoxShadow(
        color: AppPalette.shadow.withValues(alpha: isLight ? 0.05 : 0.30),
        blurRadius: 8,
        offset: const Offset(0, 2),
      ),
    ];
  }

  static List<BoxShadow> floating(Brightness brightness) {
    final bool isLight = brightness == Brightness.light;
    return <BoxShadow>[
      BoxShadow(
        color: AppPalette.shadow.withValues(alpha: isLight ? 0.04 : 0.28),
        blurRadius: 2,
        offset: const Offset(0, 1),
      ),
      BoxShadow(
        color: AppPalette.shadow.withValues(alpha: isLight ? 0.08 : 0.38),
        blurRadius: 20,
        offset: const Offset(0, 8),
      ),
    ];
  }
}
