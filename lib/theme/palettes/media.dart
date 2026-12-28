import 'package:flutter/material.dart';

/// 内容型媒体调色板：封面角标、缩略图占位、二维码与 WebView 底色。
///
/// 这些颜色叠在任意封面/网页内容之上，不随应用明暗主题变化，
/// 以保证文字和二维码在任意底色上都有稳定对比度；只用于媒体内容层，
/// 不用于页面表面、卡片、文字或可交互控件。
abstract final class AppMediaPalette {
  /// 媒体角标圆角（6）：与缩略图上的时长/进度角标一致。
  static const BorderRadius badgeRadius = BorderRadius.all(Radius.circular(6));

  /// 封面上的深色遮罩（black54）：时长、分P等角标底色。
  static const Color scrim = Color(0x8A000000);

  /// 强角标底色（black87）：观看进度、私密锁等需要更高对比的角标。
  static const Color badge = Color(0xDD000000);

  /// 半透明角标底色（black 72%）：视频缩略图时长与分P。
  static const Color badgeSoft = Color(0xB8000000);

  /// 媒体角标上的文字与图标（纯白）。
  static const Color onMedia = Color(0xFFFFFFFF);

  /// 封面占位底色（black12）。
  static const Color placeholderBackground = Color(0x1F000000);

  /// 封面占位图标与轻量媒体遮罩（black45）：占位图标、选中遮罩与轻提示底。
  static const Color placeholderIcon = Color(0x73000000);

  /// 封面加载遮罩（black38）。
  static const Color loadingScrim = Color(0x61000000);

  /// 二维码占位图标与极轻媒体遮罩（black26）：占位图标底色、截图失败底。
  static const Color qrPlaceholderIcon = Color(0x42000000);

  /// 二维码白底（纯白）。
  static const Color qrBackground = Color(0xFFFFFFFF);

  /// 二维码前景（纯黑）：保证扫码识别率。
  static const Color qrForeground = Color(0xFF000000);

  /// 官方登录 WebView 的白色底（纯白）。
  static const Color webViewBackground = Color(0xFFFFFFFF);
}
