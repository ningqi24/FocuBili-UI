import 'dart:async';
import 'dart:ui';

import 'package:desktop_webview_window/desktop_webview_window.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'services/windows_experience_service.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:media_kit/media_kit.dart';
import 'package:window_manager/window_manager.dart';

import 'app.dart';
import 'core/layout/device_orientation_policy.dart';
import 'core/theme/app_theme.dart';
import 'theme/theme_bootstrap.dart';
import 'theme/typography.dart';
import 'platform/app_platform.dart';
import 'platform/platform_capabilities.dart';
import 'platform/platform_services.dart';
import 'services/app_behavior_preferences_service.dart';
import 'services/app_layout_preferences_service.dart';
import 'services/apple_video_capabilities.dart';
import 'services/cache_lifecycle.dart';
import 'services/image_resource_cache.dart';
import 'services/linux_focus_notification_service.dart';
import 'services/linux_mini_player.dart';
import 'services/media_cache_service.dart';
import 'services/problem_diagnostics_service.dart';
import 'services/subscription_service.dart';

/// 注册框架和 Dart 未捕获错误的最小诊断记录；只保存固定操作名与异常类型，绝不保存异常原文或堆栈。
void _installProblemDiagnostics() {
  final ProblemDiagnosticsService diagnostics = ProblemDiagnosticsService();
  final void Function(FlutterErrorDetails details)?
  previousFlutterErrorHandler = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    // 框架错误回调先沿用原来的控制台呈现行为，避免改变开发和测试时的报错可见性。
    previousFlutterErrorHandler?.call(details);
    // runtimeType 只包含异常类名，可帮助区分布局、状态和平台错误，同时不会带入异常正文或用户数据。
    unawaited(
      diagnostics.recordUnexpectedError(
        operation: 'flutter_framework',
        errorType: details.exception.runtimeType.toString(),
      ),
    );
  };
  PlatformDispatcher.instance.onError = (Object error, StackTrace stackTrace) {
    // Dart 异步未捕获错误同样只写固定分类和异常类名；返回 false 保留系统原有的未处理错误行为。
    unawaited(
      diagnostics.recordUnexpectedError(
        operation: 'dart_runtime',
        errorType: error.runtimeType.toString(),
      ),
    );
    return false;
  };
}

/// window_manager 是否已向 Runner 声明 HWND 就绪。
bool _windowsWindowManagerBound = false;

/// 通知 Runner：window_manager 已成功绑定窗口句柄。
Future<void> _bindWindowsWindowManager({bool force = false}) async {
  if (!force && _windowsWindowManagerBound) return;
  try {
    await windowManager.ensureInitialized();
    await const WindowsExperienceService().markWindowManagerReady();
  } on MissingPluginException {
    return;
  } on PlatformException {
    return;
  }
  if (!force) _windowsWindowManagerBound = true;
}

/// 按能力表初始化桌面媒体后端与窗口；移动平台不会加载这些桌面行为。
Future<void> _prepareWindowsDesktop({
  PlatformServices? platformServices,
}) async {
  final PlatformServices services =
      platformServices ?? PlatformServices.current;
  if (services.capabilities.playbackBackend == PlaybackBackendKind.mediaKit) {
    MediaKit.ensureInitialized();
    await AppleVideoCapabilities.initialize();
  }
  if (!services.capabilities.supportsDesktopWindow) {
    return;
  }
  // Windows 的窗口尺寸与居中由 Runner 依显示器工作区处理，这里只声明绑定就绪。
  if (services.platform == AppPlatform.windows) {
    await _bindWindowsWindowManager();
    return;
  }
  await windowManager.ensureInitialized();
  var initialSize = const Size(1280, 800);
  var minimumSize = const Size(900, 640);
  if (services.platform == AppPlatform.macos ||
      services.platform == AppPlatform.linux) {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isNotEmpty) {
      final display = views.first.display;
      final screen = display.size / display.devicePixelRatio;
      if (screen.width > 0 && screen.height > 0) {
        initialSize = Size(
          (screen.width - 40).clamp(640.0, 1280.0),
          (screen.height - 100).clamp(480.0, 800.0),
        );
        minimumSize = Size(
          initialSize.width.clamp(640.0, 900.0),
          initialSize.height.clamp(480.0, 640.0),
        );
      }
    }
  }
  if (services.platform == AppPlatform.linux) {
    LinuxMiniPlayer.normalMinimumSize = minimumSize;
  }
  await windowManager.waitUntilReadyToShow(
    WindowOptions(
      size: initialSize,
      minimumSize: minimumSize,
      center: true,
      backgroundColor: Color(0xFFF7F8FC),
      title: 'FocuBili-UI',
    ),
  );
  await windowManager.show();
  await windowManager.focus();
  if (services.platform == AppPlatform.linux) {
    await LinuxFocusNotificationBackend.instance.isAvailable();
  }
}

/// 启动页展示期间读取并解码全部声明的图片资源，避免主界面首帧出现占位或闪烁。
Future<void> _preloadStartupResources() async {
  try {
    final AssetManifest manifest = await AssetManifest.loadFromAssetBundle(
      rootBundle,
    );
    final List<String> assets = manifest.listAssets();
    // 先把所有声明资源读入内存，字体与图片随后分别由引擎和图片缓存接管。
    await Future.wait<void>(
      assets.map((String asset) async {
        try {
          await rootBundle.load(asset);
        } catch (_) {}
      }),
    );
    // 图片需要真正解码进图片缓存，主界面复用时才能首帧直接绘制。
    await Future.wait<void>(
      assets.where(_isImageAsset).map(_precacheAssetImage),
    );
  } catch (_) {}
}

/// 只预加载构建产物中的图片资源，JSON 等文本资源按需读取。
bool _isImageAsset(String asset) {
  final String lower = asset.toLowerCase();
  return lower.endsWith('.png') ||
      lower.endsWith('.jpg') ||
      lower.endsWith('.jpeg') ||
      lower.endsWith('.webp') ||
      lower.endsWith('.gif');
}

/// 启动初始化失败不应阻塞首帧，统一在这里吞掉异常。
Future<void> _ignoreStartupFailure(Future<void> task) async {
  try {
    await task;
  } catch (_) {
    // 失败时沿用默认配置继续启动。
  }
}

/// 将单张图片解码到全局图片缓存；失败时静默跳过，不阻塞启动门控。
Future<void> _precacheAssetImage(String asset) {
  final Completer<void> completer = Completer<void>();
  final ImageStream stream = AssetImage(
    asset,
  ).resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (ImageInfo image, bool synchronousCall) {
      stream.removeListener(listener);
      if (!completer.isCompleted) {
        completer.complete();
      }
    },
    onError: (Object error, StackTrace? stackTrace) {
      stream.removeListener(listener);
      if (!completer.isCompleted) {
        completer.complete();
      }
    },
  );
  stream.addListener(listener);
  return completer.future;
}

/// 记录启动阶段可降级的失败；只保留固定操作名与异常类型，符合诊断最小化原则。
void _recordStartupFailure(String operation, Object error) {
  unawaited(
    ProblemDiagnosticsService().recordUnexpectedError(
      operation: operation,
      errorType: error.runtimeType.toString(),
    ),
  );
}

/// 启动动画期间并行加载资源、预热缓存与订阅；全部完成后才显示主界面。
Future<void> _warmUpStartup() async {
  // 着色器与布局读取从 runApp 前挪到这里：启动图已经在屏幕上，
  // 这段时间不再表现为系统启动页的白屏。两者互不依赖，并行执行。
  await Future.wait<void>(<Future<void>>[
    _ignoreStartupFailure(
      LiquidGlassWidgets.initialize(enablePerformanceMonitor: false),
    ),
    _ignoreStartupFailure(const AppLayoutPreferencesService().initialize()),
  ]);
  // 提前读取底栏风格，主框架首帧直接渲染目标样式，避免先闪一下经典五格底栏。
  try {
    await AppBehaviorPreferencesService().loadLiquidGlassBottomBar();
  } catch (error) {
    _recordStartupFailure('startup_load_bottom_bar_style', error);
  }
  await _preloadStartupResources();
  try {
    await CacheLifecycle.initialize();
  } catch (error) {
    _recordStartupFailure('startup_cache_lifecycle', error);
  }
  unawaited(ImageResourceCache.cleanLegacyCache());
  unawaited(
    ImageResourceCache.instance.status().catchError(
      (Object _) => const ImageCacheUsage(0, 0, 0),
    ),
  );
  if (PlatformServices.current.capabilities.mediaCacheBackend ==
      MediaCacheBackendKind.windowsMediaKit) {
    // 缓存维护不阻塞首帧：失败只记录诊断，不阻断启动。
    unawaited(
      WindowsMediaCacheService().maintain().catchError((Object error) {
        _recordStartupFailure('startup_windows_media_cache_maintain', error);
      }),
    );
  }
  // Reconcile persisted opt-in after an upgrade/restart; disabled by default.
  try {
    await SubscriptionService.instance.initialize();
    await SubscriptionService.instance.reconcileBackgroundSchedule();
  } catch (error) {
    // Subscription storage/scheduler failures must not prevent app startup.
    // The subscriptions page exposes its persisted/error status for retry.
    _recordStartupFailure('startup_subscription_restore', error);
  }
}

/// 初始化 Flutter 绑定、系统栏样式，并启动FocuBili-UI应用。
Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  // WebView2 子窗口进程只绘制插件标题栏，不重复初始化完整FocuBili-UI应用。
  if (runWebViewTitleBarWidget(args)) {
    return;
  }
  _installProblemDiagnostics();
  // 启动页已改为手写动画，不再需要预解码图片；runApp 直接进入首帧。
  // Android 12+ 的系统启动页是纯白且不带图标的，runApp 越早那段白屏越短。
  if (AppPlatformDetector.current == AppPlatform.ios) {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isNotEmpty) {
      await SystemChrome.setPreferredOrientations(
        DeviceOrientationPolicy.startupOrientations(
          logicalSize: DeviceOrientationPolicy.logicalSizeForView(views.first),
          isMobile: true,
        ),
      );
    }
  }
  await _prepareWindowsDesktop();
  // Android 启动方向由 MainActivity 在 Flutter 首帧前决定，避免未稳定的窗口尺寸把平板误判成手机。
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // 首帧主题：主题偏好与字体预读并行启动，各自有超时上限，
  // 总等待取两者中的最大值（400ms / 600ms），不超过原生启动屏的容忍度。
  final Future<AppThemeBootstrap> themeLoad = AppThemeBootstrap.load();
  final Future<void> fontLoad = _preloadStartupFonts();
  final AppThemeBootstrap initialTheme = await themeLoad;
  await fontLoad;
  // 按首帧实际明暗设置系统栏图标，避免启动阶段图标颜色闪变。
  SystemChrome.setSystemUIOverlayStyle(
    AppTheme.systemOverlayStyle(
      initialTheme.resolveBrightness(
        WidgetsBinding.instance.platformDispatcher.platformBrightness,
      ),
    ),
  );
  runApp(
    LiquidGlassWidgets.wrap(
      // MaterialApp 下必须桥接应用主题的明暗，否则玻璃边框和阴影在系统深色模式下会错位。
      brightnessResolver: Theme.maybeBrightnessOf,
      child: FocuBiliApp(
        checkForUpdatesOnStart: true,
        // 真实启动展示启动页；资源加载与缓存预热全部完成后进入主界面。
        showSplash: true,
        startupTasks: _warmUpStartup,
        initialTheme: initialTheme,
      ),
    ),
  );
}

/// 并行预读随包字体，最多等待 600ms；缺失或超时都静默跳过。
Future<void> _preloadStartupFonts() async {
  try {
    await AppFonts.preload().timeout(AppFonts.preloadTimeout);
  } catch (_) {
    // 字体资源缺失或加载超时都不阻塞启动，沿用系统默认字体。
    return;
  }
}
