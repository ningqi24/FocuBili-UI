import 'package:flutter/material.dart';

import '../tokens.dart';

/// 笔记域内容型调色板：仅用于时间点笔记分享长图卡片（纸页 / 经典两套固定美术稿）。
///
/// 边界：
/// - 只用于 `VideoNoteShareCard` 及 `VideoNoteSharePreviewDialog` 的导出画布容器装饰（
///   纸页卡底、经典渐变画布、画布内文字层级、截图占位与画布内标签圆角/字号）。
/// - 这些是导出 PNG 的固定美术稿，**不随明暗主题变化**（跟随用户 seedColor 的预览按钮与
///   弹窗外壳仍走 `context.tokens` / `ColorScheme` 语义色，不进本调色板）。
/// - 跨 feature 媒体层共享的纯白/纯黑沿用 `AppPalette.white` / `AppPalette.black` 或
///   `AppMediaPalette.onMedia`，本类不重复定义纯白（如经典卡 `onCanvas` 直接引用 `AppPalette.white`）。
abstract final class AppNotesPalette {
  // --- 经典分享卡：深靛蓝紫渐变画布（固定美术稿，不随明暗变化）---

  /// 经典卡渐变起始色（0xFF111A36）。
  static const Color classicGradientStart = Color(0xFF111A36);

  /// 经典卡渐变中间色（0xFF243F78）。
  static const Color classicGradientMiddle = Color(0xFF243F78);

  /// 经典卡渐变结束色（0xFF4A376D）。
  static const Color classicGradientEnd = Color(0xFF4A376D);

  /// 经典卡背景装饰光斑：青蓝光晕（0x334FC3F7）。
  static const Color classicGlowBlue = Color(0x334FC3F7);

  /// 经典卡背景装饰光斑：珊瑚橙光晕（0x33FF8A65）。
  static const Color classicGlowCoral = Color(0x33FF8A65);

  /// 经典卡标签图标浅蓝（0xFFAFCBFF）。
  static const Color classicTagIcon = Color(0xFFAFCBFF);

  // --- 纸页分享卡：暖白纸面 + 深墨字 + 品牌蓝（固定美术稿，不随明暗变化）---

  /// 纸页卡底色（0xFFFFFEFA）。
  static const Color paper = Color(0xFFFFFEFA);

  /// 纸页卡主文字墨色（0xFF192B41）。
  static const Color paperInk = Color(0xFF192B41);

  /// 纸页卡正文墨色（0xFF324152）。
  static const Color paperBody = Color(0xFF324152);

  /// 纸页卡次级说明文字（0xFF5C6978）。
  static const Color paperMuted = Color(0xFF5C6978);

  /// 纸页卡强调蓝（时间点、书签色块，0xFF185BB2）。
  static const Color paperAccent = Color(0xFF185BB2);

  /// 纸页卡分隔发丝线（0xFFDAE1E9）。
  static const Color paperLine = Color(0xFFDAE1E9);

  /// 纸页卡截图占位底色（0xFFEAF1FD）。
  static const Color paperFramePlaceholder = Color(0xFFEAF1FD);

  // --- 经典卡画布内文字层级与半透明填充（固定画布白，不随明暗变化）---

  /// 经典卡画布主文字（纯白，复用全局白色常量）。
  static const Color onClassic = AppPalette.white;

  /// 经典卡画布次级标签文字（白 70%）。
  static const Color onClassicMuted = Color(0xB3FFFFFF);

  /// 经典卡画布辅助标签文字（白 60%）。
  static const Color onClassicSubtle = Color(0x99FFFFFF);

  /// 经典卡画布弱化/空态提示文字（白 54%）。
  static const Color onClassicFaint = Color(0x8AFFFFFF);

  /// 经典卡画布正文文字（白 94%，避免纯白过曝）。
  static const Color onClassicBody = Color(0xF0FFFFFF);

  /// 经典卡来源面板填充（白 9%）。
  static const Color classicPanelFill = Color(0x17FFFFFF);

  /// 经典卡标签填充（白 10%）。
  static const Color classicTagFill = Color(0x1AFFFFFF);

  /// 经典卡来源面板描边（白 12%）。
  static const Color onClassicHairline = Color(0x1FFFFFFF);

  // --- 分享卡画布内圆角与固定字号（画布固定宽度导出，不随 textTheme 缩放）---

  /// 经典卡来源面板圆角（22）。
  static const double panelRadius = 22;

  /// 品牌图标圆角（10）。
  static const double brandLogoRadius = 10;

  /// 纸页卡截图圆角（7）与经典卡截图圆角（18）。
  static const double paperFrameRadius = 7;
  static const double classicFrameRadius = 18;

  static const double fontMicro = 10;
  static const double fontLabel = 11;
  static const double fontPaperCaption = 11.5;
  static const double fontCaption = 12;
  static const double fontMeta = 13;
  static const double fontBody = 14;
  static const double fontBodyLarge = 15.5;
  static const double fontLead = 16;
  static const double fontHeading = 17;
  static const double fontTime = 20;
  static const double fontHero = 29;
  static const double fontPaperTitle = 31;

  // --- 预览弹窗外壳非海报专属的装饰色（纸页预览框配色，仅日间浅色）---

  /// 浅色预览弹窗外壳底色（0xFFF0F3F7）：仅用于日间预览 Dialog 背景，非导出海报纸色。
  static const Color previewShellLight = Color(0xFFF0F3F7);

  /// 浅色预览内容边框色（0xFFD8DFE6）与样式选择器轨道底色（0xFFE2E8EF）。
  static const Color previewBorderLight = Color(0xFFD8DFE6);
  static const Color styleTrackLight = Color(0xFFE2E8EF);

  /// 笔记分享按钮圆角（13，设计稿微调档）。
  static const double shareButtonRadius = 13;

  /// 经典旧品牌蓝种子色（0xFF1677FF）：用于识别旧默认强调色并沿用笔记蓝色预览。
  static const Color legacySeedBlue = Color(0xFF1677FF);
}
