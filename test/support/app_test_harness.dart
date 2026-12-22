import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/core/theme/app_theme.dart';

/// 统一的测试主题壳：让 Widget 测试默认拿到与生产一致的明暗主题。
///
/// 现有测试里的裸 MaterialApp 可逐步迁移到这里；Phase 1 起 context.tokens
/// 依赖 AppTheme 注入的 ThemeExtension，缺少时会触发 assert。
MaterialApp appTestApp({
  required Widget home,
  ThemeMode themeMode = ThemeMode.light,
  Color? seedColor,
  String? title,
  Map<String, WidgetBuilder>? routes,
  TransitionBuilder? builder,
  NavigatorObserver? navigatorObserver,
}) {
  final ThemeData light = seedColor == null
      ? AppTheme.light()
      : AppTheme.light(seedColor: seedColor);
  final ThemeData dark = seedColor == null
      ? AppTheme.dark()
      : AppTheme.dark(seedColor: seedColor);
  return MaterialApp(
    title: title ?? 'FocuBili-UI Test',
    theme: light,
    darkTheme: dark,
    themeMode: themeMode,
    home: home,
    routes: routes ?? const <String, WidgetBuilder>{},
    builder: builder,
    navigatorObservers: navigatorObserver == null
        ? const <NavigatorObserver>[]
        : <NavigatorObserver>[navigatorObserver],
  );
}

/// 以指定明暗模式泵入测试壳并等待首帧稳定。
Future<void> pumpAppTestWidget(
  WidgetTester tester,
  Widget home, {
  ThemeMode themeMode = ThemeMode.light,
  Color? seedColor,
  Map<String, WidgetBuilder>? routes,
  TransitionBuilder? builder,
  NavigatorObserver? navigatorObserver,
}) async {
  await tester.pumpWidget(
    appTestApp(
      home: home,
      themeMode: themeMode,
      seedColor: seedColor,
      routes: routes,
      builder: builder,
      navigatorObserver: navigatorObserver,
    ),
  );
}
