import 'package:flutter/material.dart';

/// 播放器域内容型调色板。
///
/// 边界：仅用于播放器画面叠加层、听视频深底、互动分支、字幕预览与 A-B 重复浮层
/// （以及这些区域的配套预览/尺寸调节面板）。这些颜色叠在任意视频/网页内容之上，
/// **不随明暗主题变化**；不用于页面表面、卡片、正文文字或可交互控件。
///
/// 与 [AppMediaPalette] 共享的色（纯白 onMedia、black54 遮罩 scrim、black87 角标 badge、
/// black45 占位/轻遮罩 placeholderIcon、black26 极轻遮罩 qrPlaceholderIcon、纯黑 AppPalette.black）
/// 一律复用对方常量，本类不重复定义同值颜色。
abstract final class AppPlayerPalette {
  /// 听视频/纯音频模式深底（0xFF17131B）。
  static const Color audioOnlyBackground = Color(0xFF17131B);

  /// 横屏控制栏大小预览的渐变上端（0xFF20232A）。
  static const Color previewGradientTop = Color(0xFF20232A);

  /// 横屏控制栏大小预览的渐变下端（0xFF101217）。
  static const Color previewGradientBottom = Color(0xFF101217);

  /// 弹幕 RGB 合成时的全不透明 Alpha 掩码（0xFF000000）。
  static const int danmakuAlphaMask = 0xFF000000;

  /// 画面叠加层的次级文字/图标（白 70%，0xB3FFFFFF）。
  static const Color onMediaMuted = Color(0xB3FFFFFF);

  /// 画面叠加层的弱化说明文字（白 60%，0x99FFFFFF）。
  static const Color onMediaSubtle = Color(0x99FFFFFF);

  /// 画面叠加层的更淡文字（白 54%，0x8AFFFFFF）。
  static const Color onMediaFaint = Color(0x8AFFFFFF);

  /// 画面叠加层的禁用态图标（白 38%，0x61FFFFFF）。
  static const Color onMediaDisabled = Color(0x61FFFFFF);

  /// 画面叠加层的分隔/描边（白 24%，0x3DFFFFFF）。
  static const Color dividerOnMedia = Color(0x3DFFFFFF);

  /// 画面叠加层的发丝线（白 12%，0x1FFFFFFF）。
  static const Color hairlineOnMedia = Color(0x1FFFFFFF);

  /// 互动分支未选中按钮底色（黑 44%，0x70000000）。
  static const Color choiceOverlay = Color(0x70000000);

  /// 互动分支提示/字幕文字阴影与遮罩（黑 78%，0xC7000000）。
  static const Color choiceInkShadow = Color(0xC7000000);

  /// 播放完成遮罩暗底（黑 84%，0xD6000000）。
  static const Color completionScrim = Color(0xD6000000);

  /// 快进/快退反馈底层暗遮罩（黑 28%，0x47000000）。
  static const Color feedbackScrim = Color(0x47000000);

  /// 快进/快退反馈提示卡暗底（黑 82%，0xD1000000）。
  static const Color feedbackCardBackground = Color(0xD1000000);

  /// 快进/快退箭头淡出终点（白 25%，0x40FFFFFF）。
  static const Color feedbackArrowFaded = Color(0x40FFFFFF);

  /// 进度浮层/字幕条遮罩（黑 62%，0x9E000000）。
  static const Color overlayScrim = Color(0x9E000000);

  /// 侧边笔记/控制栏按钮遮罩（黑 58%，0x94000000）。
  static const Color sideControlScrim = Color(0x94000000);

  /// 播放器功能面板模态遮罩（黑 46%，0x75000000）。
  static const Color panelBarrier = Color(0x75000000);

  /// 时间轴非激活进度段（白 52%，0x85FFFFFF）。
  static const Color timelineInactive = Color(0x85FFFFFF);

  /// A-B 重复浮层拖拽手柄高亮（0x29A9C6FF）。
  static const Color abRepeatGripHighlight = Color(0x29A9C6FF);

  /// A-B 重复浮层拖拽手柄图标（0xBBDCE7FB）。
  static const Color abRepeatGripIcon = Color(0xBBDCE7FB);

  /// A-B 重复浮层深色面板底（0xDE111827）。
  static const Color abRepeatSurface = Color(0xDE111827);

  /// A-B 重复浮层描边（0x3DE3EDFF）。
  static const Color abRepeatBorder = Color(0x3DE3EDFF);

  /// A-B 重复浮层小项描边（0x22C2D9FF）。
  static const Color abRepeatTileBorder = Color(0x22C2D9FF);

  /// A-B 重复浮层主文字/强调色（0xFFBDDAFF）。
  static const Color abRepeatAccent = Color(0xFFBDDAFF);

  /// A-B 重复浮层未设置时间点底色（0x12BFD6FE）。
  static const Color abRepeatTileIdle = Color(0x12BFD6FE);

  /// A-B 重复浮层已设置时间点底色（0x2199BAFF）。
  static const Color abRepeatTileActive = Color(0x2199BAFF);

  /// A-B 重复浮层时间标签文字（0xFFF2F6FF）。
  static const Color abRepeatLabel = Color(0xFFF2F6FF);

  /// A-B 重复浮层主操作底色（0x2A8FB8FF）。
  static const Color abRepeatActionPrimary = Color(0x2A8FB8FF);

  /// A-B 重复浮层选中操作底色（0x1EBCD3FF）。
  static const Color abRepeatActionSelected = Color(0x1EBCD3FF);

  /// A-B 重复浮层主操作图标色（0xFFABD0FF）。
  static const Color abRepeatActionPrimaryIcon = Color(0xFFABD0FF);

  /// A-B 重复浮层普通操作图标色（0xE6ECF2FF）。
  static const Color abRepeatActionIcon = Color(0xE6ECF2FF);

  /// A-B 重复浮层分隔线（0x39D6E5FF）。
  static const Color abRepeatDivider = Color(0x39D6E5FF);

  /// 字幕安全区预览画布渐变的左上端（0xFF34585B）。
  static const Color subtitlePreviewStageTop = Color(0xFF34585B);

  /// 字幕安全区预览画布渐变的右下端（0xFF19363B）。
  static const Color subtitlePreviewStageBottom = Color(0xFF19363B);

  /// 字幕预览网格线（0x22D9E6CD）。
  static const Color subtitlePreviewGrid = Color(0x22D9E6CD);

  /// 字幕预览参考线（0x668FAFA7）。
  static const Color subtitlePreviewGuide = Color(0x668FAFA7);

  /// 字幕预览示例曲线（0xFFACDCCF）。
  static const Color subtitlePreviewCurve = Color(0xFFACDCCF);

  /// 字幕预览示例切线（0xFFE1BB80）。
  static const Color subtitlePreviewTangent = Color(0xFFE1BB80);

  /// 播放器画面叠加域字号档位（仅限画面叠加层、封面角标与听视频画布内文字）：
  /// 不进入 AppSemanticSizes，避免与全局 textTheme 字号体系双轨。
  static const double fontMicro = 9;
  static const double fontCaptionSmall = 10;
  static const double fontCaption = 11;
  static const double fontLabel = 12;
  static const double fontLabelLarge = 13;
  static const double fontBody = 14;
  static const double fontTitle = 16;
  static const double fontHeading = 17;
  static const double fontDisplay = 20;
}
