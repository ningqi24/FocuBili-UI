import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'accents.dart';

/// 设计系统唯一真相源：原始 Token → 语义 Token → ThemeExtension → context 扩展。
///
/// 约定：
/// - 原始 Token（*Raw / AppPalette）只允许在 lib/theme/ 内部引用；
/// - 业务 Widget 只通过 `context.tokens` 读取语义 Token；
/// - 明暗映射集中在 [AppSemanticColors] / [AppSemanticGlass] / [AppSemanticShadows]。

// ───────────── 原始 Token ─────────────

/// 间距原始值。
abstract final class AppSpaceRaw {
  static const double s0 = 0;
  static const double s2 = 2;
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s48 = 48;
}

/// 尺寸原始值。
abstract final class AppSizeRaw {
  static const double touchTarget = 44;
  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double iconLg = 24;
  static const double barTitle = 20;

  /// 弹窗可滚动正文的最大高度占屏幕高度的比例（0.6）。
  static const double dialogScrollMaxHeightFactor = 0.6;
}

/// 圆角原始值。
abstract final class AppRadiusRaw {
  static const double micro = 4;
  static const double xs = 6;
  static const double controlSmall = 8;
  static const double sm = 10;
  static const double panelSmall = 12;
  static const double md = 14;
  static const double section = 18;
  static const double card = 22;
  static const double panel = 24;
  static const double pill = 999;
}

/// 描边宽度原始值。
abstract final class AppStrokeRaw {
  static const double hairline = 0.5;
  static const double regular = 1;
  static const double focus = 2;
}

/// 动效原始值：时长、曲线与弹簧。
abstract final class AppMotionRaw {
  static const Duration feedback = Duration(milliseconds: 100);
  static const Duration state = Duration(milliseconds: 140);
  static const Duration enter = Duration(milliseconds: 150);
  static const Duration exit = Duration(milliseconds: 120);
  static const Duration breathe = Duration(milliseconds: 1200);

  /// 常规 SnackBar 停留时长：跨 feature 的默认结果提示（3 秒）。
  static const Duration snackBar = Duration(seconds: 3);

  /// 短 SnackBar 停留时长：极短完成提示（2 秒，如导入完成、恢复默认布局）。
  static const Duration snackBarShort = Duration(seconds: 2);

  /// 双击手势反馈的停留时长：与播放器手势提示保持一致（1.2 秒）。
  static const Duration feedbackHold = Duration(milliseconds: 1200);

  /// 主题明暗切换的过渡时长。
  static const Duration themeSwitch = Duration(milliseconds: 140);

  /// 快速退场（80ms）：播放器弹出菜单等紧凑浮层。
  static const Duration exitFast = Duration(milliseconds: 80);

  /// 播放器控制层/章节显隐动画（180ms）。
  static const Duration overlay = Duration(milliseconds: 180);

  /// 播放器控制栏淡出（260ms）。
  static const Duration controls = Duration(milliseconds: 260);

  /// 播放器合集/底部面板滑入（320ms）。
  static const Duration panel = Duration(milliseconds: 320);

  /// 笔记面板等紧凑抽屉滑入（280ms）。
  static const Duration panelQuick = Duration(milliseconds: 280);

  /// 弹窗/底部面板退场等待（300ms）：用于退场动画完成后释放输入控制器。
  static const Duration dialogExit = Duration(milliseconds: 300);

  /// 极短 SnackBar（1s）：设置预览的即时轻提示。
  static const Duration snackBarMinimal = Duration(seconds: 1);

  /// 偏长 SnackBar / 播放器内带操作提示（4s）：离线缓存等结果提示。
  static const Duration snackBarNotice = Duration(seconds: 4);

  /// 长结果 SnackBar（6s）：批量下载结果摘要。
  static const Duration snackBarLong = Duration(seconds: 6);

  /// 播放器动作反馈保持（700ms）：长按倍速等瞬时状态图标。
  static const Duration actionHint = Duration(milliseconds: 700);

  /// 滚动标签停留（900ms）与往返间歇（650ms）：播放器章节/标题跑马灯。
  static const Duration marqueeHold = Duration(milliseconds: 900);
  static const Duration marqueePause = Duration(milliseconds: 650);

  /// 呼吸按钮周期（1600ms）：订阅引导主按钮的柔和呼吸。
  static const Duration breatheSlow = Duration(milliseconds: 1600);

  /// 更新源辉光周期（1800ms）与间歇（850ms）：订阅源新内容提示光晕。
  static const Duration shimmer = Duration(milliseconds: 1800);
  static const Duration shimmerPause = Duration(milliseconds: 850);

  /// 专注完成庆祝礼花单次飘落时长（3000ms）。
  static const Duration celebration = Duration(milliseconds: 3000);

  /// 极光背景漂移一轮（20s）：三团柔光缓慢漂移的完整周期。
  static const Duration auroraDrift = Duration(seconds: 20);

  /// 列表交错入场每档延迟（40ms）：AppStaggeredFadeIn 的默认步进。
  static const Duration staggerStep = Duration(milliseconds: 40);

  /// 可编辑卡片编辑抖动周期（920ms）：卡片反复轻微倾斜。
  static const Duration cardWiggle = Duration(milliseconds: 920);

  /// 可编辑卡片位置过渡（160ms）：拖动换位与滚动对齐。
  static const Duration cardShift = Duration(milliseconds: 160);

  /// 可编辑卡片移除散片动画（360ms）：十二片向外散开。
  static const Duration cardBurst = Duration(milliseconds: 360);

  /// 启动页手写动画书写时长（1600ms）：笔画从空白写到完整。
  static const Duration splashWrite = Duration(milliseconds: 1600);

  /// 启动页写完后的停留时长（400ms）：让用户看清完整的字。
  static const Duration splashHold = Duration(milliseconds: 400);

  /// 启动页淡出切换到主界面的时长（320ms）。
  static const Duration splashSwitch = Duration(milliseconds: 320);

  /// 启动页手写缓入缓出曲线：起笔稍慢、中段流畅、收笔回缓。
  static const Curve easeInOutCubic = Curves.easeInOutCubic;

  /// 缓入缓出曲线：用于双色插值的呼吸过渡。
  static const Curve easeInOut = Curves.easeInOut;

  /// 播放器快进/快退反馈动画（650ms）。
  static const Duration feedbackAnim = Duration(milliseconds: 650);

  /// 播放器章节进度填充动画（900ms）。
  static const Duration chapterFill = Duration(milliseconds: 900);

  /// 线性进度/淡入曲线：用于需要匀速的播放器进度动画。
  static const Curve linear = Curves.linear;
  static const Curve easeOut = Curves.easeOut;
  static const Curve easeIn = Curves.easeIn;
  static const Curve easeOutCubic = Curves.easeOutCubic;
  static const Curve easeInCubic = Curves.easeInCubic;

  /// 快启快收：起步快、收尾稳。
  static const Curve enterCurve = Cubic(0.2, 0.0, 0.0, 1.0);
  static const Curve exitCurve = Cubic(0.4, 0.0, 1.0, 1.0);
  static const Curve stateCurve = Cubic(0.2, 0.0, 0.0, 1.0);

  /// 轻回弹：只用于小元素的出现，幅度极克制（兼容旧 AppCurves.gentleSpring）。
  static const Curve gentleSpring = Cubic(0.34, 1.32, 0.64, 1);

  static const SpringDescription pressSpring = SpringDescription(
    mass: 1,
    stiffness: 420,
    damping: 30,
  );
  static const SpringDescription settleSpring = SpringDescription(
    mass: 1,
    stiffness: 280,
    damping: 26,
  );
}

/// 内容层不透明度：用于列表选中、浮层表面与播放器进度等需要半透明叠加的语义值。
abstract final class AppOpacityRaw {
  static const double selection = 0.32;
  static const double selectionStrong = 0.45;
  static const double noteSelected = 0.22;
  static const double noteIdle = 0.18;
  static const double surfaceElevated = 0.9;
  static const double panel = 0.97;
  static const double scrollbar = 0.55;
  static const double chapterActive = 0.72;
  static const double chapterIdle = 0.2;
}

/// 语义不透明度。
@immutable
class AppSemanticOpacity {
  const AppSemanticOpacity();

  double get selection => AppOpacityRaw.selection;
  double get selectionStrong => AppOpacityRaw.selectionStrong;
  double get noteSelected => AppOpacityRaw.noteSelected;
  double get noteIdle => AppOpacityRaw.noteIdle;
  double get surfaceElevated => AppOpacityRaw.surfaceElevated;
  double get panel => AppOpacityRaw.panel;
  double get scrollbar => AppOpacityRaw.scrollbar;
  double get chapterActive => AppOpacityRaw.chapterActive;
  double get chapterIdle => AppOpacityRaw.chapterIdle;

  /// 订阅源「有新内容」辉光描边透明度基数（0.55）。
  /// 用途边界：仅订阅源轨道 _SourceChip 未读辉光脉冲使用，非通用透明度。
  double get subscriptionGlowBorderBase => 0.55;

  /// 订阅源新内容辉光描边透明度振幅（0.4，峰值 0.95）。
  double get subscriptionGlowBorderSpan => 0.4;

  /// 订阅源新内容辉光阴影透明度基数（0.08）。
  double get subscriptionGlowShadowBase => 0.08;

  /// 订阅源新内容辉光阴影透明度振幅（0.17，峰值 0.25）。
  double get subscriptionGlowShadowSpan => 0.17;

  /// 专注统计趋势图网格线不透明度（0.55）。
  double get focusChartGrid => 0.55;

  /// 专注统计趋势面积渐变起始/结束透明度（0.28 / 0.02）。
  double get focusChartFillTop => 0.28;
  double get focusChartFillBottom => 0.02;

  /// 播放器专注进度轨道未激活段不透明度（0.3）。
  double get focusTrackMuted => 0.3;

  /// 极光背景三团柔光不透明度（0.10 / 0.07 / 0.05）。
  double get auroraGlow => 0.10;
  double get auroraGlowSecondary => 0.07;
  double get auroraGlowTertiary => 0.05;

  /// 极光径向渐变末端完全透明（0）。
  double get auroraGlowFadeEnd => 0;

  /// 骨架屏基础色/高光不透明度（0.07 / 0.13）。
  double get skeletonBase => 0.07;
  double get skeletonHighlight => 0.13;

  /// 可编辑看板停用/收起分组标题不透明度（0.45）。
  double get sectionTitleDim => 0.45;

  /// 笔记详情视频来源卡底色不透明度（0.70）。
  double get sourceCardFill => 0.70;

  /// 笔记详情横屏参考区与元信息胶囊底色不透明度（0.72）。
  double get widePaneFill => 0.72;
}

/// 模糊半径原始值。
abstract final class AppBlurRaw {
  static const double bar = 20;
  static const double overlay = 24;
  static const double card = 16;
}

/// 原始色板：只允许在 lib/theme/ 内使用。
abstract final class AppPalette {
  // 中性阶 · 明
  static const Color ink = Color(0xFF1A1A20);
  static const Color paper = Color(0xFFFAFAF8);
  static const Color white = Color(0xFFFFFFFF);
  static const Color sunken = Color(0xFFF1F0EC);
  static const Color rule = Color(0xFFE4E3DE);
  static const Color muted = Color(0xFF6E6E78);
  // 中性阶 · 暗
  static const Color inkDark = Color(0xFFEDEDF2);
  static const Color backgroundDark = Color(0xFF121216);
  static const Color surfaceDark = Color(0xFF1C1C22);
  static const Color sunkenDark = Color(0xFF232329);
  static const Color ruleDark = Color(0xFF2E2E36);
  static const Color mutedDark = Color(0xFF9B9BA5);
  // 品牌与强调
  static const Color brand = Color(defaultThemeSeedColorValue);
  static const Color brandDark = Color(0xFFFFB3C8);
  static const Color brandOnDark = Color(0xFF3A0A1A);
  static const Color brandContainer = Color(0xFFFDE3EB);
  static const Color brandContainerDark = Color(0xFF5E2237);
  static const Color onBrandContainer = Color(0xFF6A1B33);
  static const Color onBrandContainerDark = Color(0xFFFFD9E4);
  static const Color nationalDay = Color(nationalDayRedValue);
  // 状态
  static const Color success = Color(0xFF4F7A5F);
  static const Color warning = Color(0xFF8A6A33);
  static const Color error = Color(0xFFA8443C);
  static const Color errorDark = Color(0xFFC9736B);
  static const Color errorOnDark = Color(0xFF2A1210);
  // 装饰 / 结构
  static const Color homeTopLight = Color(0xFFFCFCFA);
  static const Color homeBottomLight = Color(0xFFF4F4F0);
  static const Color homeTopDark = Color(0xFF16161B);
  static const Color homeBottomDark = Color(0xFF121216);
  static const Color starLight = Color(0xFFB98727);
  static const Color starDark = Color(0xFFE2BD72);
  static const Color shadow = Color(0xFF1A1A20);
  static const Color black = Color(0xFF000000);
  static const Color transparent = Color(0x00000000);
  static const Color switchThumbSelected = Color(0xFFFFF8F2);
}

// ───────────── 语义 Token ─────────────

/// 语义颜色：页面与组件只按角色取色，不直接引用原始色板。
@immutable
class AppSemanticColors {
  const AppSemanticColors({
    required this.surfaceCanvas,
    required this.surfaceCard,
    required this.surfaceSunken,
    required this.surfaceOverlay,
    required this.homeGradientTop,
    required this.homeGradientBottom,
    required this.festivalStar,
    required this.splashBackground,
    required this.splashInk,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textDisabled,
    required this.textOnAccent,
    required this.textOnAccentContainer,
    required this.borderSubtle,
    required this.borderSubtleSoft,
    required this.borderStrong,
    required this.borderFocus,
    required this.accent,
    required this.accentContainer,
    required this.accentSoft,
    required this.onAccent,
    required this.onAccentContainer,
    required this.success,
    required this.warning,
    required this.error,
    required this.scrim,
  });

  final Color surfaceCanvas;
  final Color surfaceCard;
  final Color surfaceSunken;
  final Color surfaceOverlay;
  final Color homeGradientTop;
  final Color homeGradientBottom;
  final Color festivalStar;
  final Color splashBackground;
  final Color splashInk;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color textDisabled;
  final Color textOnAccent;
  final Color textOnAccentContainer;

  /// 完整发丝线（rule 色）：实体卡片、输入框与组件边框。
  final Color borderSubtle;

  /// 柔和分组边框（rule 色 60% 透明度）：仅用于设置分组容器外框与内部分隔线，
  /// 不用于可交互控件边界；需要与 [borderSubtle] 区分层级时使用。
  final Color borderSubtleSoft;

  final Color borderStrong;
  final Color borderFocus;
  final Color accent;
  final Color accentContainer;
  final Color accentSoft;
  final Color onAccent;
  final Color onAccentContainer;
  final Color success;
  final Color warning;
  final Color error;
  final Color scrim;

  /// 透明色：用于清除边框或背景时避免业务层引用 `Colors.transparent`。
  Color get transparent => AppPalette.transparent;

  /// 浅色语义映射。
  factory AppSemanticColors.light(AppAccentColors a) {
    return AppSemanticColors(
      surfaceCanvas: AppPalette.paper,
      surfaceCard: AppPalette.white,
      surfaceSunken: AppPalette.sunken,
      surfaceOverlay: AppPalette.white.withValues(alpha: 0.86),
      homeGradientTop: AppPalette.homeTopLight,
      homeGradientBottom: AppPalette.homeBottomLight,
      festivalStar: AppPalette.starLight.withValues(alpha: 0.42),
      splashBackground: AppPalette.white,
      splashInk: a.lightPrimary,
      textPrimary: AppPalette.ink,
      textSecondary: AppPalette.muted,
      textTertiary: AppPalette.muted.withValues(alpha: 0.72),
      textDisabled: AppPalette.muted.withValues(alpha: 0.5),
      textOnAccent: a.lightOnPrimary,
      textOnAccentContainer: a.lightOnContainer,
      borderSubtle: AppPalette.rule,
      borderSubtleSoft: AppPalette.rule.withValues(alpha: 0.6),
      borderStrong: AppPalette.ink.withValues(alpha: 0.12),
      borderFocus: a.lightPrimary,
      accent: a.lightPrimary,
      accentContainer: a.lightContainer,
      accentSoft: a.lightPrimary.withValues(alpha: 0.12),
      onAccent: a.lightOnPrimary,
      onAccentContainer: a.lightOnContainer,
      success: AppPalette.success,
      warning: AppPalette.warning,
      error: AppPalette.error,
      scrim: AppPalette.black.withValues(alpha: 0.32),
    );
  }

  /// 深色语义映射。
  factory AppSemanticColors.dark(AppAccentColors a) {
    return AppSemanticColors(
      surfaceCanvas: AppPalette.backgroundDark,
      surfaceCard: AppPalette.surfaceDark,
      surfaceSunken: AppPalette.sunkenDark,
      surfaceOverlay: AppPalette.surfaceDark.withValues(alpha: 0.86),
      homeGradientTop: AppPalette.homeTopDark,
      homeGradientBottom: AppPalette.homeBottomDark,
      festivalStar: AppPalette.starDark.withValues(alpha: 0.48),
      splashBackground: AppPalette.white,
      splashInk: a.darkPrimary,
      textPrimary: AppPalette.inkDark,
      textSecondary: AppPalette.mutedDark,
      textTertiary: AppPalette.mutedDark.withValues(alpha: 0.72),
      textDisabled: AppPalette.mutedDark.withValues(alpha: 0.5),
      textOnAccent: a.darkOnPrimary,
      textOnAccentContainer: a.darkOnContainer,
      borderSubtle: AppPalette.ruleDark,
      borderSubtleSoft: AppPalette.ruleDark.withValues(alpha: 0.6),
      borderStrong: AppPalette.white.withValues(alpha: 0.14),
      borderFocus: a.darkPrimary,
      accent: a.darkPrimary,
      accentContainer: a.darkContainer,
      accentSoft: a.darkPrimary.withValues(alpha: 0.16),
      onAccent: a.darkOnPrimary,
      onAccentContainer: a.darkOnContainer,
      success: AppPalette.success,
      warning: AppPalette.warning,
      error: AppPalette.errorDark,
      scrim: AppPalette.black.withValues(alpha: 0.48),
    );
  }

  static Color _c(Color a, Color b, double t) => Color.lerp(a, b, t)!;

  /// 明暗主题切换时逐字段插值。
  static AppSemanticColors lerp(
    AppSemanticColors a,
    AppSemanticColors b,
    double t,
  ) {
    return AppSemanticColors(
      surfaceCanvas: _c(a.surfaceCanvas, b.surfaceCanvas, t),
      surfaceCard: _c(a.surfaceCard, b.surfaceCard, t),
      surfaceSunken: _c(a.surfaceSunken, b.surfaceSunken, t),
      surfaceOverlay: _c(a.surfaceOverlay, b.surfaceOverlay, t),
      homeGradientTop: _c(a.homeGradientTop, b.homeGradientTop, t),
      homeGradientBottom: _c(a.homeGradientBottom, b.homeGradientBottom, t),
      festivalStar: _c(a.festivalStar, b.festivalStar, t),
      splashBackground: _c(a.splashBackground, b.splashBackground, t),
      splashInk: _c(a.splashInk, b.splashInk, t),
      textPrimary: _c(a.textPrimary, b.textPrimary, t),
      textSecondary: _c(a.textSecondary, b.textSecondary, t),
      textTertiary: _c(a.textTertiary, b.textTertiary, t),
      textDisabled: _c(a.textDisabled, b.textDisabled, t),
      textOnAccent: _c(a.textOnAccent, b.textOnAccent, t),
      textOnAccentContainer: _c(
        a.textOnAccentContainer,
        b.textOnAccentContainer,
        t,
      ),
      borderSubtle: _c(a.borderSubtle, b.borderSubtle, t),
      borderSubtleSoft: _c(a.borderSubtleSoft, b.borderSubtleSoft, t),
      borderStrong: _c(a.borderStrong, b.borderStrong, t),
      borderFocus: _c(a.borderFocus, b.borderFocus, t),
      accent: _c(a.accent, b.accent, t),
      accentContainer: _c(a.accentContainer, b.accentContainer, t),
      accentSoft: _c(a.accentSoft, b.accentSoft, t),
      onAccent: _c(a.onAccent, b.onAccent, t),
      onAccentContainer: _c(a.onAccentContainer, b.onAccentContainer, t),
      success: _c(a.success, b.success, t),
      warning: _c(a.warning, b.warning, t),
      error: _c(a.error, b.error, t),
      scrim: _c(a.scrim, b.scrim, t),
    );
  }
}

/// 语义间距：不随明暗变化。
@immutable
class AppSemanticSpacing {
  const AppSemanticSpacing();

  double get pageHorizontal => AppSpaceRaw.s16;
  double get cardPadding => AppSpaceRaw.s12;
  EdgeInsets get page => EdgeInsets.symmetric(horizontal: pageHorizontal);
  EdgeInsets get card => EdgeInsets.all(cardPadding);
  EdgeInsets get cardRoomy => const EdgeInsets.all(AppSpaceRaw.s16);
  double get section => AppSpaceRaw.s24;
  double get inline => AppSpaceRaw.s8;
  double get tight => AppSpaceRaw.s4;
  double get touchTarget => AppSizeRaw.touchTarget;
}

/// 语义尺寸：图标与触控区。
@immutable
class AppSemanticSizes {
  const AppSemanticSizes();

  double get touchTarget => AppSizeRaw.touchTarget;
  double get iconSm => AppSizeRaw.iconSm;
  double get iconMd => AppSizeRaw.iconMd;
  double get iconLg => AppSizeRaw.iconLg;
  double get barTitle => AppSizeRaw.barTitle;

  /// 笔记分 P 标签文字字号（16）：仅用于笔记编辑器 P 角标，替代 textTheme 覆写数值。
  double get notePartLabelFontSize => 16;
  double get dialogScrollMaxHeightFactor =>
      AppSizeRaw.dialogScrollMaxHeightFactor;
}

/// 语义圆角。
@immutable
class AppSemanticRadii {
  const AppSemanticRadii();

  /// 微型圆角（4）：进度条/角标点等极小元素。
  BorderRadius get micro => BorderRadius.circular(AppRadiusRaw.micro);

  /// 小圆角（6）：媒体角标、微型封面等紧凑元素。
  BorderRadius get xs => BorderRadius.circular(AppRadiusRaw.xs);

  /// 小控件圆角（8）：缩略图容器、紧凑按钮等。
  BorderRadius get controlSmall =>
      BorderRadius.circular(AppRadiusRaw.controlSmall);

  /// 小面板圆角（12）：浮层小面板、列表项容器。
  BorderRadius get panelSmall => BorderRadius.circular(AppRadiusRaw.panelSmall);

  BorderRadius get card => BorderRadius.circular(AppRadiusRaw.card);
  BorderRadius get panel => BorderRadius.circular(AppRadiusRaw.panel);
  BorderRadius get section => BorderRadius.circular(AppRadiusRaw.section);
  BorderRadius get control => BorderRadius.circular(AppRadiusRaw.md);
  BorderRadius get chip => BorderRadius.circular(AppRadiusRaw.sm);
  BorderRadius get pill => BorderRadius.circular(AppRadiusRaw.pill);
  BorderRadius get sheet =>
      const BorderRadius.vertical(top: Radius.circular(AppRadiusRaw.panel));
}

/// 语义描边宽度。
@immutable
class AppSemanticStroke {
  const AppSemanticStroke();

  double get hairline => AppStrokeRaw.hairline;
  double get regular => AppStrokeRaw.regular;
  double get focus => AppStrokeRaw.focus;
}

/// 语义动效：时长、曲线与弹簧。
@immutable
class AppSemanticMotion {
  const AppSemanticMotion();

  Duration get feedback => AppMotionRaw.feedback;
  Duration get state => AppMotionRaw.state;
  Duration get enter => AppMotionRaw.enter;
  Duration get exit => AppMotionRaw.exit;
  Duration get breathe => AppMotionRaw.breathe;
  Duration get snackBar => AppMotionRaw.snackBar;
  Duration get snackBarShort => AppMotionRaw.snackBarShort;
  Duration get feedbackHold => AppMotionRaw.feedbackHold;
  Duration get themeSwitch => AppMotionRaw.themeSwitch;
  Curve get enterCurve => AppMotionRaw.enterCurve;
  Curve get exitCurve => AppMotionRaw.exitCurve;
  Curve get stateCurve => AppMotionRaw.stateCurve;
  SpringDescription get pressSpring => AppMotionRaw.pressSpring;
  SpringDescription get settleSpring => AppMotionRaw.settleSpring;
  Duration get exitFast => AppMotionRaw.exitFast;
  Duration get overlay => AppMotionRaw.overlay;
  Duration get controls => AppMotionRaw.controls;
  Duration get panel => AppMotionRaw.panel;
  Duration get panelQuick => AppMotionRaw.panelQuick;
  Duration get dialogExit => AppMotionRaw.dialogExit;
  Duration get snackBarMinimal => AppMotionRaw.snackBarMinimal;
  Duration get snackBarNotice => AppMotionRaw.snackBarNotice;
  Duration get snackBarLong => AppMotionRaw.snackBarLong;
  Duration get actionHint => AppMotionRaw.actionHint;
  Duration get marqueeHold => AppMotionRaw.marqueeHold;
  Duration get marqueePause => AppMotionRaw.marqueePause;
  Duration get breatheSlow => AppMotionRaw.breatheSlow;
  Duration get shimmer => AppMotionRaw.shimmer;
  Duration get shimmerPause => AppMotionRaw.shimmerPause;
  Duration get celebration => AppMotionRaw.celebration;
  Duration get auroraDrift => AppMotionRaw.auroraDrift;
  Duration get staggerStep => AppMotionRaw.staggerStep;
  Duration get cardWiggle => AppMotionRaw.cardWiggle;
  Duration get cardShift => AppMotionRaw.cardShift;
  Duration get cardBurst => AppMotionRaw.cardBurst;
  Duration get splashWrite => AppMotionRaw.splashWrite;
  Duration get splashHold => AppMotionRaw.splashHold;
  Duration get splashSwitch => AppMotionRaw.splashSwitch;
  Curve get easeInOut => AppMotionRaw.easeInOut;
  Duration get feedbackAnim => AppMotionRaw.feedbackAnim;
  Duration get chapterFill => AppMotionRaw.chapterFill;
  Curve get linear => AppMotionRaw.linear;
  Curve get easeOut => AppMotionRaw.easeOut;
  Curve get easeIn => AppMotionRaw.easeIn;
  Curve get easeOutCubic => AppMotionRaw.easeOutCubic;
  Curve get easeInCubic => AppMotionRaw.easeInCubic;
  Curve get easeInOutCubic => AppMotionRaw.easeInOutCubic;
}

/// 语义玻璃材质：模糊半径、染色与发丝线。
@immutable
class AppSemanticGlass {
  const AppSemanticGlass({
    required this.barBlur,
    required this.overlayBlur,
    required this.cardBlur,
    required this.barTint,
    required this.overlayTint,
    required this.cardTint,
    required this.dockTint,
    required this.hairline,
    required this.hairlineWidth,
  });

  final double barBlur;
  final double overlayBlur;
  final double cardBlur;
  final Color barTint;
  final Color overlayTint;
  final Color cardTint;
  final Color dockTint;
  final Color hairline;
  final double hairlineWidth;

  /// 浅色玻璃映射。
  factory AppSemanticGlass.light() => AppSemanticGlass(
    barBlur: AppBlurRaw.bar,
    overlayBlur: AppBlurRaw.overlay,
    cardBlur: AppBlurRaw.card,
    barTint: AppPalette.white.withValues(alpha: 0.18),
    overlayTint: AppPalette.white.withValues(alpha: 0.86),
    cardTint: AppPalette.white.withValues(alpha: 0.72),
    dockTint: AppPalette.white.withValues(alpha: 0.05),
    hairline: AppPalette.rule.withValues(alpha: 0.9),
    hairlineWidth: AppStrokeRaw.hairline,
  );

  /// 深色玻璃映射。
  factory AppSemanticGlass.dark() => AppSemanticGlass(
    barBlur: AppBlurRaw.bar,
    overlayBlur: AppBlurRaw.overlay,
    cardBlur: AppBlurRaw.card,
    barTint: AppPalette.backgroundDark.withValues(alpha: 0.22),
    overlayTint: AppPalette.surfaceDark.withValues(alpha: 0.86),
    cardTint: AppPalette.surfaceDark.withValues(alpha: 0.72),
    dockTint: AppPalette.white.withValues(alpha: 0.05),
    hairline: AppPalette.white.withValues(alpha: 0.08),
    hairlineWidth: AppStrokeRaw.hairline,
  );

  static double _d(double a, double b, double t) => a + (b - a) * t;

  /// 明暗主题切换时逐字段插值。
  static AppSemanticGlass lerp(
    AppSemanticGlass a,
    AppSemanticGlass b,
    double t,
  ) {
    return AppSemanticGlass(
      barBlur: _d(a.barBlur, b.barBlur, t),
      overlayBlur: _d(a.overlayBlur, b.overlayBlur, t),
      cardBlur: _d(a.cardBlur, b.cardBlur, t),
      barTint: Color.lerp(a.barTint, b.barTint, t)!,
      overlayTint: Color.lerp(a.overlayTint, b.overlayTint, t)!,
      cardTint: Color.lerp(a.cardTint, b.cardTint, t)!,
      dockTint: Color.lerp(a.dockTint, b.dockTint, t)!,
      hairline: Color.lerp(a.hairline, b.hairline, t)!,
      hairlineWidth: _d(a.hairlineWidth, b.hairlineWidth, t),
    );
  }
}

/// 语义阴影：明暗各一套，层级克制。
@immutable
class AppSemanticShadows {
  const AppSemanticShadows({required this.card, required this.overlay});

  final List<BoxShadow> card;
  final List<BoxShadow> overlay;

  /// 浅色阴影映射。
  factory AppSemanticShadows.light() => AppSemanticShadows(
    card: <BoxShadow>[
      BoxShadow(
        color: AppPalette.shadow.withValues(alpha: 0.04),
        blurRadius: 2,
        offset: const Offset(0, 1),
      ),
      BoxShadow(
        color: AppPalette.shadow.withValues(alpha: 0.06),
        blurRadius: 16,
        offset: const Offset(0, 6),
      ),
    ],
    overlay: <BoxShadow>[
      BoxShadow(
        color: AppPalette.shadow.withValues(alpha: 0.04),
        blurRadius: 2,
        offset: const Offset(0, 1),
      ),
      BoxShadow(
        color: AppPalette.shadow.withValues(alpha: 0.08),
        blurRadius: 24,
        offset: const Offset(0, 12),
      ),
    ],
  );

  /// 深色阴影映射：更深的投影配合描边维持层级。
  factory AppSemanticShadows.dark() => AppSemanticShadows(
    card: <BoxShadow>[
      BoxShadow(
        color: AppPalette.black.withValues(alpha: 0.24),
        blurRadius: 2,
        offset: const Offset(0, 1),
      ),
      BoxShadow(
        color: AppPalette.black.withValues(alpha: 0.32),
        blurRadius: 16,
        offset: const Offset(0, 6),
      ),
    ],
    overlay: <BoxShadow>[
      BoxShadow(
        color: AppPalette.black.withValues(alpha: 0.24),
        blurRadius: 2,
        offset: const Offset(0, 1),
      ),
      BoxShadow(
        color: AppPalette.black.withValues(alpha: 0.40),
        blurRadius: 24,
        offset: const Offset(0, 12),
      ),
    ],
  );

  static List<BoxShadow> _lerpShadows(
    List<BoxShadow> a,
    List<BoxShadow> b,
    double t,
  ) {
    final int count = a.length < b.length ? a.length : b.length;
    return <BoxShadow>[
      for (int i = 0; i < count; i++) BoxShadow.lerp(a[i], b[i], t)!,
    ];
  }

  /// 明暗主题切换时逐字段插值。
  static AppSemanticShadows lerp(
    AppSemanticShadows a,
    AppSemanticShadows b,
    double t,
  ) {
    return AppSemanticShadows(
      card: _lerpShadows(a.card, b.card, t),
      overlay: _lerpShadows(a.overlay, b.overlay, t),
    );
  }
}

/// 系统栏样式：透明状态栏/导航栏，图标亮度跟随主题。
abstract final class AppSystemUi {
  static SystemUiOverlayStyle overlayStyle(Brightness brightness) {
    final bool isLight = brightness == Brightness.light;
    return SystemUiOverlayStyle(
      statusBarColor: AppPalette.transparent,
      statusBarIconBrightness: isLight ? Brightness.dark : Brightness.light,
      statusBarBrightness: isLight ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: AppPalette.transparent,
      systemNavigationBarDividerColor: AppPalette.transparent,
      systemNavigationBarIconBrightness: isLight
          ? Brightness.dark
          : Brightness.light,
    );
  }
}

// ───────────── ThemeExtension 与 context 扩展 ─────────────

/// 语义 Token 的唯一载体，通过 ThemeExtension 注入 ThemeData。
@immutable
class AppSemanticTokens extends ThemeExtension<AppSemanticTokens> {
  const AppSemanticTokens({
    required this.brightness,
    required this.colors,
    required this.glass,
    required this.shadows,
  });

  final Brightness brightness;
  final AppSemanticColors colors;
  final AppSemanticGlass glass;
  final AppSemanticShadows shadows;

  // 不随明暗变化的布局/动效 Token 用常量 getter，避免换肤时重复插值。
  AppSemanticSpacing get spacing => const AppSemanticSpacing();
  AppSemanticSizes get sizes => const AppSemanticSizes();
  AppSemanticRadii get radii => const AppSemanticRadii();
  AppSemanticStroke get stroke => const AppSemanticStroke();
  AppSemanticMotion get motion => const AppSemanticMotion();
  AppSemanticOpacity get opacity => const AppSemanticOpacity();

  /// 浅色语义 Token。
  factory AppSemanticTokens.light(AppAccentColors accent) {
    return AppSemanticTokens(
      brightness: Brightness.light,
      colors: AppSemanticColors.light(accent),
      glass: AppSemanticGlass.light(),
      shadows: AppSemanticShadows.light(),
    );
  }

  /// 深色语义 Token。
  factory AppSemanticTokens.dark(AppAccentColors accent) {
    return AppSemanticTokens(
      brightness: Brightness.dark,
      colors: AppSemanticColors.dark(accent),
      glass: AppSemanticGlass.dark(),
      shadows: AppSemanticShadows.dark(),
    );
  }

  @override
  AppSemanticTokens copyWith({
    Brightness? brightness,
    AppSemanticColors? colors,
    AppSemanticGlass? glass,
    AppSemanticShadows? shadows,
  }) {
    return AppSemanticTokens(
      brightness: brightness ?? this.brightness,
      colors: colors ?? this.colors,
      glass: glass ?? this.glass,
      shadows: shadows ?? this.shadows,
    );
  }

  @override
  AppSemanticTokens lerp(covariant AppSemanticTokens? other, double t) {
    if (other == null) {
      return this;
    }
    return AppSemanticTokens(
      brightness: t < 0.5 ? brightness : other.brightness,
      colors: AppSemanticColors.lerp(colors, other.colors, t),
      glass: AppSemanticGlass.lerp(glass, other.glass, t),
      shadows: AppSemanticShadows.lerp(shadows, other.shadows, t),
    );
  }
}

/// 语义 Token 的 context 读取入口。
///
/// Widget 只允许通过这里读取设计决策；缺少 [AppSemanticTokens] 时在 debug
/// 模式直接断言，避免悄悄回退到写死值。
extension AppTokensContext on BuildContext {
  /// 读取语义 Token；要求上层由 AppTheme.light()/dark() 构建主题。
  AppSemanticTokens get tokens {
    final AppSemanticTokens? tokens = Theme.of(
      this,
    ).extension<AppSemanticTokens>();
    assert(
      tokens != null,
      '未找到 AppSemanticTokens：请用 AppTheme.light()/dark() 构建 ThemeData，'
      '测试里请使用 test/support/app_test_harness.dart 注入主题。',
    );
    return tokens ?? AppSemanticTokens.light(AppAccentColors.brand);
  }

  /// Material 标准语义角色（由同一份手写 ColorScheme 提供）。
  ColorScheme get scheme => Theme.of(this).colorScheme;

  /// 系统「减弱动态效果」开关。
  bool get reduceMotion => MediaQuery.maybeDisableAnimationsOf(this) ?? false;

  /// 动效时长：减弱动态下折叠为零。
  Duration motionDuration(Duration base) => reduceMotion ? Duration.zero : base;

  /// 动效曲线：减弱动态下退化为线性。
  Curve motionCurve(Curve base) => reduceMotion ? Curves.linear : base;
}
