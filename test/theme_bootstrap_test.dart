import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/app.dart';
import 'package:focubili/features/profile/app_theme_mode_controller.dart';
import 'package:focubili/services/app_theme_mode_service.dart';
import 'package:focubili/services/first_launch_service.dart';
import 'package:focubili/theme/theme.dart';
import 'support/app_test_harness.dart';

/// 记录读取次数的主题服务：用来确认已加载时不再读盘。
class _CountingThemeModeService extends AppThemeModeService {
  int loadCalls = 0;
  int loadColorCalls = 0;

  @override
  Future<ThemeMode> load() async {
    loadCalls++;
    return ThemeMode.dark;
  }

  @override
  Future<Color> loadColor() async {
    loadColorCalls++;
    return const Color(0xFF4CAF50);
  }
}

/// 永不返回的主题服务：模拟慢设备上 >400ms 才回的本地偏好读取。
class _NeverThemeModeService extends AppThemeModeService {
  @override
  Future<ThemeMode> load() => Completer<ThemeMode>().future;

  @override
  Future<Color> loadColor() => Completer<Color>().future;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('AppThemeBootstrap.load', () {
    test('读取已保存的深色与强调色', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'appearance.theme_mode': 'dark',
        'appearance.theme_color': 0xFF4CAF50,
      });
      final AppThemeBootstrap theme = await AppThemeBootstrap.load();
      expect(theme.mode, ThemeMode.dark);
      expect(theme.seedColor.toARGB32(), 0xFF4CAF50);
    });

    test('没有保存记录时回退跟随系统与品牌粉', () async {
      final AppThemeBootstrap theme = await AppThemeBootstrap.load();
      expect(theme.mode, ThemeMode.system);
      expect(theme.seedColor.toARGB32(), defaultThemeSeedColorValue);
    });

    test('读取超过 400ms 回退默认值且不抛异常', () async {
      expect(
        AppThemeBootstrap.defaultTimeout,
        const Duration(milliseconds: 400),
      );
      final AppThemeBootstrap theme = await AppThemeBootstrap.load(
        service: _NeverThemeModeService(),
      );
      expect(theme.mode, ThemeMode.system);
      expect(theme.seedColor.toARGB32(), defaultThemeSeedColorValue);
    });

    test('把外观模式与平台亮度解析为实际明暗', () {
      expect(
        AppThemeBootstrap.brightnessOf(ThemeMode.dark, Brightness.light),
        Brightness.dark,
      );
      expect(
        AppThemeBootstrap.brightnessOf(ThemeMode.light, Brightness.dark),
        Brightness.light,
      );
      expect(
        AppThemeBootstrap.brightnessOf(ThemeMode.system, Brightness.dark),
        Brightness.dark,
      );
      const AppThemeBootstrap dark = AppThemeBootstrap(mode: ThemeMode.dark);
      expect(dark.resolveBrightness(Brightness.light), Brightness.dark);
    });
  });

  group('首帧主题', () {
    testWidgets('保存的深色与强调色在首帧生效', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'appearance.theme_mode': 'dark',
        'appearance.theme_color': 0xFF4CAF50,
        FirstLaunchService.agreementAcceptedKey: true,
        FirstLaunchService.loginGuideShownKey: true,
      });
      final AppThemeBootstrap theme = await AppThemeBootstrap.load();
      await tester.pumpWidget(appTestRoot(initialTheme: theme));
      // 只泵一帧：首帧就必须是保存的深色与强调色。
      final ThemeData first = Theme.of(
        tester.element(find.byType(Scaffold).first),
      );
      expect(first.brightness, Brightness.dark);
      expect(first.colorScheme.primary.toARGB32(), 0xFF4CAF50);
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      // 让首页会话读取留下的 12 秒超时计时器走完，避免 pending timer 断言。
      await tester.pump(const Duration(seconds: 13));
    });

    testWidgets('保存的亮度下系统栏图标亮度正确', (WidgetTester tester) async {
      final AppThemeBootstrap dark = AppThemeBootstrap(mode: ThemeMode.dark);
      final SystemUiOverlayStyle style = AppTheme.systemOverlayStyle(
        dark.resolveBrightness(Brightness.light),
      );
      expect(style.statusBarIconBrightness, Brightness.light);
      expect(style.systemNavigationBarIconBrightness, Brightness.light);
      expect(style.statusBarColor, Colors.transparent);
    });
  });

  group('AppThemeModeController 初始主题', () {
    test('带初始主题时已加载且不再读盘', () async {
      final _CountingThemeModeService service = _CountingThemeModeService();
      final AppThemeModeController controller = AppThemeModeController(
        service: service,
        initialMode: ThemeMode.dark,
        initialSeedColor: const Color(0xFF4CAF50),
      );
      addTearDown(controller.dispose);
      expect(controller.loaded, isTrue);
      expect(controller.mode, ThemeMode.dark);
      expect(controller.seedColor.toARGB32(), 0xFF4CAF50);
      await controller.initialize();
      expect(service.loadCalls, 0);
      expect(service.loadColorCalls, 0);
    });

    test('无初始主题时 initialize 只读一次并置 loaded', () async {
      final _CountingThemeModeService service = _CountingThemeModeService();
      final AppThemeModeController controller = AppThemeModeController(
        service: service,
      );
      addTearDown(controller.dispose);
      expect(controller.loaded, isFalse);
      await controller.initialize();
      expect(controller.loaded, isTrue);
      expect(controller.mode, ThemeMode.dark);
      expect(controller.seedColor.toARGB32(), 0xFF4CAF50);
      expect(service.loadCalls, 1);
      expect(service.loadColorCalls, 1);
      await controller.initialize();
      expect(service.loadCalls, 1);
      expect(service.loadColorCalls, 1);
    });
  });

  group('减弱动态', () {
    testWidgets('开启时主题动画时长为零，关闭时为 140ms', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        FirstLaunchService.agreementAcceptedKey: true,
        FirstLaunchService.loginGuideShownKey: true,
      });
      tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(const FocuBiliApp());
      expect(
        tester
            .widget<MaterialApp>(find.byType(MaterialApp))
            .themeAnimationDuration,
        Duration.zero,
      );
      tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue();
      await tester.pump();
      expect(
        tester
            .widget<MaterialApp>(find.byType(MaterialApp))
            .themeAnimationDuration,
        const Duration(milliseconds: 140),
      );
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
