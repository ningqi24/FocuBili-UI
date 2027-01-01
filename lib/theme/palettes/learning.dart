import 'package:flutter/material.dart';

/// 学习清单域内容型调色板：仅用于学科分组可选外观色（用户数据）。
///
/// 边界：
/// - 只承载 `LearningFolderBadge` / 分组颜色选择器使用的 7 个固定分组色板；
///   这些是用户保存的分组外观偏好，不随明暗主题变化，也不随 seedColor 改变。
/// - 分组徽标的黑/白混合基色沿用 `AppPalette.black` / `AppPalette.white`；
///   页面文字、卡片、分隔线、按钮仍走 `context.tokens` / `ColorScheme` 语义色。
abstract final class AppLearningPalette {
  /// 分组蓝色（默认色，0xFF638EFF）。
  static const Color folderBlue = Color(0xFF638EFF);

  /// 分组青色（0xFF36D7CA）。
  static const Color folderTeal = Color(0xFF36D7CA);

  /// 分组绿色（0xFF69D677）。
  static const Color folderGreen = Color(0xFF69D677);

  /// 分组黄色（0xFFFFC346）。
  static const Color folderYellow = Color(0xFFFFC346);

  /// 分组粉色（0xFFFF729F）。
  static const Color folderPink = Color(0xFFFF729F);

  /// 分组紫色（0xFFB99BFF）。
  static const Color folderPurple = Color(0xFFB99BFF);

  /// 分组橙色（0xFFFF9366）。
  static const Color folderOrange = Color(0xFFFF9366);
}
