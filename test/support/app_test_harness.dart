import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/core/theme/app_theme.dart';
import 'package:focubili/app.dart';
import 'package:focubili/theme/theme_bootstrap.dart';

/// 统一的测试主题壳：让 Widget 测试默认拿到与生产一致的明暗主题。
///
/// 现有测试里的裸 MaterialApp 可逐步迁移到这里；Phase 1 起 context.tokens
/// 依赖 AppTheme 注入的 ThemeExtension，缺少时会触发 assert。
MaterialApp appTestApp({
  required Widget home,
  ThemeMode themeMode = ThemeMode.light,
  Color? seedColor,
  AppThemeBootstrap? initialTheme,
  String? title,
  Map<String, WidgetBuilder>? routes,
  RouteFactory? onGenerateRoute,
  TransitionBuilder? builder,
  NavigatorObserver? navigatorObserver,
  List<NavigatorObserver>? navigatorObservers,
  GlobalKey<NavigatorState>? navigatorKey,
  ThemeData? theme,
  ThemeData? darkTheme,
  Locale? locale,
  Iterable<Locale>? supportedLocales,
  Iterable<LocalizationsDelegate<dynamic>>? localizationsDelegates,
  bool debugShowCheckedModeBanner = true,
}) {
  final ThemeMode effectiveMode = initialTheme?.mode ?? themeMode;
  final Color? effectiveSeed = initialTheme?.seedColor ?? seedColor;
  final ThemeData light =
      theme ??
      (effectiveSeed == null
          ? AppTheme.light()
          : AppTheme.light(seedColor: effectiveSeed));
  final ThemeData dark =
      darkTheme ??
      (effectiveSeed == null
          ? AppTheme.dark()
          : AppTheme.dark(seedColor: effectiveSeed));
  return MaterialApp(
    title: title ?? 'FocuBili-UI Test',
    debugShowCheckedModeBanner: debugShowCheckedModeBanner,
    navigatorKey: navigatorKey,
    theme: light,
    darkTheme: dark,
    themeMode: effectiveMode,
    home: home,
    locale: locale,
    supportedLocales: supportedLocales ?? const <Locale>[Locale('en', 'US')],
    localizationsDelegates: localizationsDelegates,
    routes: routes ?? const <String, WidgetBuilder>{},
    onGenerateRoute: onGenerateRoute,
    builder: builder,
    navigatorObservers: <NavigatorObserver>[
      ...?navigatorObservers,
      ?navigatorObserver,
    ],
  );
}

/// 以指定明暗模式泵入测试壳并等待首帧稳定。
Future<void> pumpAppTestWidget(
  WidgetTester tester,
  Widget home, {
  ThemeMode themeMode = ThemeMode.light,
  Color? seedColor,
  AppThemeBootstrap? initialTheme,
  Map<String, WidgetBuilder>? routes,
  TransitionBuilder? builder,
  NavigatorObserver? navigatorObserver,
  List<NavigatorObserver>? navigatorObservers,
  GlobalKey<NavigatorState>? navigatorKey,
  ThemeData? theme,
  ThemeData? darkTheme,
  bool debugShowCheckedModeBanner = true,
}) async {
  await tester.pumpWidget(
    appTestApp(
      home: home,
      themeMode: themeMode,
      seedColor: seedColor,
      initialTheme: initialTheme,
      routes: routes,
      builder: builder,
      navigatorObserver: navigatorObserver,
      navigatorObservers: navigatorObservers,
      navigatorKey: navigatorKey,
      theme: theme,
      darkTheme: darkTheme,
      debugShowCheckedModeBanner: debugShowCheckedModeBanner,
    ),
  );
}

/// 用启动前预读结果启动真实根组件：首帧主题测试入口。
Widget appTestRoot({AppThemeBootstrap? initialTheme}) {
  return FocuBiliApp(initialTheme: initialTheme);
}
