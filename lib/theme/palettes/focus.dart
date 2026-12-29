import 'package:flutter/material.dart';

/// 专注域内容型调色板：仅用于专注分享海报画布、刻度尺分享卡与专注完成礼花 Canvas。
///
/// 边界：这些画布是导出/分享的固定美术稿，配色独立于当前应用明暗主题与全局
/// ColorScheme，不随深色模式变化。不用于普通页面表面、卡片背景、正文文字或
/// 可交互控件；界面内的运行/暂停状态色请使用 `context.tokens.colors.success`
/// 或 ColorScheme 语义色。
abstract final class AppFocusPalette {
  // --- 专注完成深蓝紫分享海报画布 ---

  /// 海报渐变起始色：深靛蓝（0xFF111A3A）。
  static const Color posterGradientStart = Color(0xFF111A3A);

  /// 海报渐变中间色：深宝蓝（0xFF223A75）。
  static const Color posterGradientMiddle = Color(0xFF223A75);

  /// 海报渐变结束色：暗紫（0xFF4F3A78）。
  static const Color posterGradientEnd = Color(0xFF4F3A78);

  /// 海报背景装饰光斑：青蓝光晕（0x334FC3F7）。
  static const Color posterGlowBlue = Color(0x334FC3F7);

  /// 海报背景装饰光斑：珊瑚橙光晕（0x33FF8A65）。
  static const Color posterGlowCoral = Color(0x33FF8A65);

  /// 海报顶部完成图标暖金（0xFFFFD166）。
  static const Color posterStarGold = Color(0xFFFFD166);

  /// 海报图表轴线与刻度浅蓝（0xFFAFCBFF）。
  static const Color posterChartAccent = Color(0xFFAFCBFF);

  /// 海报图表渐变填充顶（0x66AFCBFF）。
  static const Color posterChartFillTop = Color(0x66AFCBFF);

  /// 海报图表渐变填充底（0x00AFCBFF，同色透明端）。
  static const Color posterChartFillBottom = Color(0x00AFCBFF);

  // --- 刻度尺（Ruler）3:4 固定美术分享卡画布 ---

  /// 尺面纸色（0xFFF5F2E9）。
  static const Color rulerPaper = Color(0xFFF5F2E9);

  /// 尺面墨色文字/刻度（0xFF142E47）。
  static const Color rulerInk = Color(0xFF142E47);

  /// 尺面次级灰蓝文字（0xFF465F71）。
  static const Color rulerMuted = Color(0xFF465F71);

  /// 尺面品牌蓝强调（0xFF204BAA）。
  static const Color rulerBlue = Color(0xFF204BAA);

  /// 尺面浅蓝刻度辅助色（0xFFC5DFF9）。
  static const Color rulerCool = Color(0xFFC5DFF9);

  /// 尺面橙色系时间刻度强调（0xFFFFAA79）。
  static const Color rulerOrange = Color(0xFFFFAA79);

  /// 尺面浅蓝网格色（0xFFB5C5D2）。
  static const Color rulerGrid = Color(0xFFB5C5D2);

  /// 尺面渐变插值起点（0xFF9EBEE1）。
  static const Color rulerShadeLight = Color(0xFF9EBEE1);

  /// 刻度浅色叠加透明度（0.39）：已过刻度的半透明辅助线。
  static const double rulerTickDimAlpha = 0.39;

  /// 刻度首格/其余格不透明度（0.5 / 0.38）。
  static const double rulerTickPrimaryAlpha = 0.5;
  static const double rulerTickSecondaryAlpha = 0.38;

  // --- 专注完成礼花粒子色板（Canvas 固定高饱和彩色纸片） ---

  /// 礼花纸片色板：红、琥珀、天蓝、草绿、紫。
  static const List<Color> confettiColors = <Color>[
    Colors.redAccent,
    Colors.amber,
    Colors.lightBlueAccent,
    Colors.greenAccent,
    Colors.purpleAccent,
  ];

  /// 礼花纸片不透明度（0.9）。
  static const double confettiOpacity = 0.9;

  /// 礼花纸片固定像素圆角半径（2）。
  static const double confettiPieceRadius = 2;

  // --- 分享画布上的白色文字/线条层级（固定美术稿，不随明暗变化） ---

  /// 画布主文字/图标/已绘制刻度（纯白 0xFFFFFFFF）。
  static const Color onCanvas = Color(0xFFFFFFFF);

  /// 画布次级文字（white70 0xB3FFFFFF）。
  static const Color onCanvasMuted = Color(0xB3FFFFFF);

  /// 画布辅助标签/坐标轴文字（white60 0x99FFFFFF）。
  static const Color onCanvasSubtle = Color(0x99FFFFFF);

  /// 画布弱化文字（white54 0x8AFFFFFF）。
  static const Color onCanvasFaint = Color(0x8AFFFFFF);

  /// 画布描边/分隔发丝线（white12 0x1FFFFFFF）。
  static const Color onCanvasHairline = Color(0x1FFFFFFF);

  /// 海报趋势图水平网格线（0x33FFFFFF）。
  static const Color posterAxisLine = Color(0x33FFFFFF);

  /// 海报卡片/指标块半透明白底透明度（0.09 / 0.08 / 0.10）。
  static const double posterCardFillAlpha = 0.09;
  static const double posterMetricFillAlpha = 0.08;
  static const double posterTileFillAlpha = 0.10;

  /// 分享画布圆角：关联视频块（14）、指标大块（22）、品牌图标（10）。
  static const double posterCardRadius = 14;
  static const double posterMetricRadius = 22;
  static const double posterChipRadius = 10;

  /// 刻度尺卡左上角应用图标圆角（5）。
  static const double rulerLogoRadius = 5;

  /// 海报圆角（28）：专注分享海报画布外框圆角。
  static const double posterCanvasRadius = 28;

  /// 海报卡片圆角档（15）：指标小块外框。
  static const double posterTileRadius = 15;

  /// 分享海报画布固定字号档（不随 AppSemanticSizes 或 textTheme 缩放，画布本身固定尺寸）：
  static const double fontTiny = 7;
  static const double fontMicro = 8;
  static const double fontNano = 9;
  static const double fontCaption = 10;
  static const double fontLabel = 11;
  static const double fontSmall = 12;
  static const double fontNote = 13;
  static const double fontBody = 14;
  static const double fontLead = 15;
  static const double fontHeading = 17;
  static const double fontMetric = 19;
  static const double fontBadge = 20;
  static const double fontTitle = 24;
  static const double fontRulerTitle = 25;
  static const double fontHero = 30;
  static const double fontPosterTimer = 38;
  static const double fontDisplay = 56;
}
