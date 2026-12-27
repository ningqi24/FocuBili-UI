import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'package:focubili/core/ui/ui.dart';
import 'package:focubili/features/profile/favorite_videos_page.dart';
import 'package:focubili/features/profile/login_page.dart';
import 'package:focubili/features/profile/official_web_login_page.dart';
import 'package:focubili/features/profile/profile_page.dart';
import 'package:focubili/features/profile/user_profile_page.dart';
import 'package:focubili/models/account_collection.dart';
import 'package:focubili/models/public_profile.dart';
import 'package:focubili/models/video_preview.dart';
import 'package:focubili/models/watch_history_entry.dart';
import 'package:focubili/platform/app_platform.dart';
import 'package:focubili/platform/platform_services.dart';
import 'package:focubili/services/bilibili_account_data_service.dart';
import 'package:focubili/services/bilibili_auth_service.dart';
import 'package:focubili/services/bilibili_interaction_service.dart';
import 'package:focubili/services/bilibili_public_content_service.dart';
import 'package:focubili/services/bilibili_service.dart';
import 'package:focubili/services/dashboard_layout_service.dart';
import 'package:focubili/services/image_resource_cache.dart';
import 'package:focubili/services/watch_history_service.dart';
import 'package:focubili/theme/theme.dart';

import 'subscription_compact_ui_test.dart'
    show captureSubscriptionUi, loadBetaReviewFonts;
import 'support/app_test_harness.dart';

/// 合成半透明角标叠在指定底色上的颜色。
Color _composite(Color foreground, Color background) {
  final double alpha = foreground.a + background.a * (1 - foreground.a);
  return Color.fromARGB(
    255,
    (((foreground.r * foreground.a +
                    background.r * background.a * (1 - foreground.a)) /
                alpha) *
            255)
        .round(),
    (((foreground.g * foreground.a +
                    background.g * background.a * (1 - foreground.a)) /
                alpha) *
            255)
        .round(),
    (((foreground.b * foreground.a +
                    background.b * background.a * (1 - foreground.a)) /
                alpha) *
            255)
        .round(),
  );
}

double _contrastRatio(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  final double lighter = la > lb ? la : lb;
  final double darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}

bool get _captureEnabled =>
    const String.fromEnvironment('BETA3_CAPTURE_DIR').isNotEmpty;

/// 设置测试视口尺寸并自动恢复。
void _setViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

/// 在 appTestApp 上叠加中文字体与字号比例，保证截图中文字形真实渲染。
Widget Function(BuildContext, Widget?) _reviewBuilder(double textScale) {
  return (BuildContext context, Widget? child) {
    final ThemeData theme = Theme.of(context);
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: true,
        textScaler: TextScaler.linear(textScale),
      ),
      child: Theme(
        data: theme.copyWith(
          textTheme: theme.textTheme.apply(
            fontFamily: 'BetaReview',
            fontFamilyFallback: const <String>['BetaReview'],
          ),
          primaryTextTheme: theme.primaryTextTheme.apply(
            fontFamily: 'BetaReview',
            fontFamilyFallback: const <String>['BetaReview'],
          ),
          textButtonTheme: TextButtonThemeData(
            style: (theme.textButtonTheme.style ?? const ButtonStyle())
                .copyWith(
                  textStyle: const WidgetStatePropertyAll<TextStyle>(
                    TextStyle(
                      fontFamily: 'BetaReview',
                      fontFamilyFallback: <String>['BetaReview'],
                    ),
                  ),
                ),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: (theme.filledButtonTheme.style ?? const ButtonStyle())
                .copyWith(
                  textStyle: const WidgetStatePropertyAll<TextStyle>(
                    TextStyle(
                      fontFamily: 'BetaReview',
                      fontFamilyFallback: <String>['BetaReview'],
                    ),
                  ),
                ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: (theme.outlinedButtonTheme.style ?? const ButtonStyle())
                .copyWith(
                  textStyle: const WidgetStatePropertyAll<TextStyle>(
                    TextStyle(
                      fontFamily: 'BetaReview',
                      fontFamilyFallback: <String>['BetaReview'],
                    ),
                  ),
                ),
          ),
          appBarTheme: theme.appBarTheme.copyWith(
            titleTextStyle: theme.appBarTheme.titleTextStyle?.copyWith(
              fontFamily: 'BetaReview',
              fontFamilyFallback: const <String>['BetaReview'],
            ),
          ),
        ),
        child: DefaultTextStyle(
          style: (theme.textTheme.bodyMedium ?? const TextStyle()).copyWith(
            fontFamily: 'BetaReview',
            fontFamilyFallback: const <String>['BetaReview'],
          ),
          child: child!,
        ),
      ),
    );
  };
}

Widget _reviewHost({
  required GlobalKey key,
  required Widget home,
  required ThemeMode themeMode,
  double textScale = 1,
}) {
  return RepaintBoundary(
    key: key,
    child: appTestApp(
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      builder: _reviewBuilder(textScale),
      home: home,
    ),
  );
}

/// 有界推进帧：不使用无界 pumpAndSettle，避免循环指示器触发默认 10 分钟超时。
Future<void> _pumpFrames(
  WidgetTester tester, [
  int count = 25,
  Duration step = const Duration(milliseconds: 40),
]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(step);
  }
}

Future<void> _loadReviewFonts(WidgetTester tester) async {
  await loadBetaReviewFonts(tester);
  await tester.runAsync(() async {
    final File file = File(
      '/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc',
    );
    if (await file.exists()) {
      final bytes = await file.readAsBytes();
      await (FontLoader(
        'AppSans',
      )..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)))).load();
    }
  });
}

/// 在真实异步 zone 内构建并推进带网络封面页面，使 ImageResourceCache 文件与 HTTP IO 真正完成。
Future<void> _pumpWithImages(WidgetTester tester, Widget host) async {
  await tester.runAsync(() async {
    await tester.pumpWidget(host);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      await Future<void>.delayed(const Duration(milliseconds: 40));
    }
    await tester.pump(const Duration(milliseconds: 100));
  });
}

Future<void> _capture(
  WidgetTester tester,
  GlobalKey key,
  String name, {
  bool settle = true,
}) async {
  await captureSubscriptionUi(tester, key, name, settle: settle);
}

Future<Uint8List> _renderCover(int width, int height, int seed) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  const palette = <Color>[
    Color(0xFF3D6E7E),
    Color(0xFFC46A4A),
    Color(0xFF5E6BA8),
    Color(0xFF5F8A5B),
    Color(0xFF8A5A86),
    Color(0xFFB08A3E),
  ];
  final Color base = palette[seed % palette.length];
  canvas.drawColor(base, BlendMode.src);
  final Paint accent = Paint()
    ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.72);
  canvas.drawCircle(
    Offset(width * (0.25 + (seed % 3) * 0.2), height * 0.42),
    height * 0.32,
    accent,
  );
  final Paint light = Paint()
    ..color = const Color(0xFFFFE6B8).withValues(alpha: 0.85);
  canvas.drawRect(
    Rect.fromLTWH(width * 0.12, height * 0.55, width * 0.58, height * 0.22),
    light,
  );
  final ui.Picture picture = recorder.endRecording();
  final ui.Image image = await picture.toImage(width, height);
  final ByteData? bytes = await image.toByteData(
    format: ui.ImageByteFormat.png,
  );
  image.dispose();
  picture.dispose();
  return bytes!.buffer.asUint8List();
}

class _QrHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _QrClient();
}

class _QrClient implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    if (url.path == '/x/passport-login/web/qrcode/generate') {
      return _QrRequest(
        200,
        '{"code":0,"data":{"url":"https://passport.bilibili.com/login/scan?fixture=1","qrcode_key":"fixture-qr-key-0123456789"}}',
      );
    }
    if (url.path == '/x/passport-login/web/qrcode/poll') {
      return _QrRequest(
        200,
        '{"code":0,"data":{"code":86101,"message":"未扫码"}}',
      );
    }
    return _QrRequest(404, '{"code":-404}');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _QrHeaders implements HttpHeaders {
  @override
  String? value(String name) => null;
  @override
  List<String>? operator [](String name) => null;
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _QrRequest implements HttpClientRequest {
  _QrRequest(this._status, this._body);
  final int _status;
  final String _body;
  @override
  final HttpHeaders headers = _QrHeaders();
  @override
  bool followRedirects = true;
  @override
  Future<HttpClientResponse> close() async => _QrResponse(_status, _body);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _QrResponse extends Stream<List<int>> implements HttpClientResponse {
  _QrResponse(this.statusCode, this._body);
  final String _body;
  @override
  final int statusCode;
  @override
  int get contentLength => utf8.encode(_body).length;
  @override
  List<Cookie> get cookies => const <Cookie>[];
  @override
  HttpHeaders get headers => _QrHeaders();
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream<List<int>>.value(utf8.encode(_body)).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// 已登录账号服务替身，不读取 Cookie 或网络。
class _AccountFixture extends BilibiliAuthService {
  @override
  Future<BilibiliSessionState> loadCurrentSession() async =>
      BilibiliSessionState.active(
        BilibiliAccount(
          mid: 202488,
          name: '光影学习日记',
          avatarUrl: '${_fixtureBase ?? 'https://fixture.invalid'}/avatar.png',
        ),
      );

  @override
  Future<void> logout() async {}

  @override
  Future<void> clearBilibiliSession() async {}
}

class _FakeInteractionService implements BilibiliInteractionService {
  @override
  Future<bool> loadFollowingState(int mid) async => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeVideoService implements BilibiliService {
  @override
  Future<VideoPreview> lookupVideo(String input) async =>
      VideoPreview.placeholder();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePublicContentService implements BilibiliPublicContentService {
  static const String _firstBvid = 'BV1GJ411x7h7';

  @override
  Future<CreatorProfile> loadProfile(int mid) async {
    return CreatorProfile(
      mid: 7788,
      name: '界面研习社',
      avatarUrl: '${_fixtureBase ?? 'https://fixture.invalid'}/avatar.png',
      sign: '专注 Flutter 设计令牌与交互细节，记录每周重构实践。',
      officialDescription: 'bilibili 认证：知识领域优质UP主',
      followingCount: 128,
      followerCount: 45600,
      likeCount: 128000,
    );
  }

  @override
  Future<CreatorContentPage<CreatorVideo>> loadVideos(
    int mid, {
    int page = 1,
    String keyword = '',
    CreatorVideoOrder order = CreatorVideoOrder.latest,
  }) async {
    return CreatorContentPage<CreatorVideo>(
      items: <CreatorVideo>[
        CreatorVideo(
          bvid: _firstBvid,
          title: '从硬编码颜色到语义令牌：一次完整迁移记录',
          coverUrl: '${_fixtureBase ?? 'https://fixture.invalid'}/cover-0.png',
          duration: Duration(minutes: 18, seconds: 42),
          partCount: 12,
          publishedAt: DateTime(2026, 7, 15),
          stats: VideoStats(viewCount: 128000, danmakuCount: 432),
        ),
        CreatorVideo(
          bvid: 'BV1Q541167Qg',
          title: '玻璃材质与圆角阴影的克制用法',
          coverUrl: '${_fixtureBase ?? 'https://fixture.invalid'}/cover-1.png',
          duration: Duration(minutes: 9, seconds: 5),
          partCount: 3,
          publishedAt: DateTime(2026, 7, 10),
          stats: VideoStats(viewCount: 64200, danmakuCount: 210),
        ),
        CreatorVideo(
          bvid: 'BV1xx411c7mD',
          title: '播放器控制栏信息层级拆解',
          coverUrl: '${_fixtureBase ?? 'https://fixture.invalid'}/cover-2.png',
          duration: Duration(minutes: 24, seconds: 11),
          partCount: 1,
          publishedAt: DateTime(2026, 7, 3),
          stats: VideoStats(viewCount: 31900, danmakuCount: 88),
        ),
        CreatorVideo(
          bvid: 'BV1abcdef12',
          title: '内容型调色板为什么不该跟随明暗主题切换',
          coverUrl: '${_fixtureBase ?? 'https://fixture.invalid'}/cover-3.png',
          duration: Duration(minutes: 15, seconds: 36),
          partCount: 1,
          publishedAt: DateTime(2026, 6, 28),
          stats: VideoStats(viewCount: 22100, danmakuCount: 51),
        ),
      ],
      page: page,
      hasMore: false,
      totalCount: 4,
    );
  }

  @override
  Future<CreatorContentPage<CreatorArticle>> loadArticles(
    int mid, {
    int page = 1,
  }) async => const CreatorContentPage<CreatorArticle>(
    items: <CreatorArticle>[],
    page: 1,
    hasMore: false,
    totalCount: 0,
  );

  @override
  Future<CreatorContentPage<CreatorCollection>> loadCollections(
    int mid, {
    int page = 1,
  }) async => const CreatorContentPage<CreatorCollection>(
    items: <CreatorCollection>[],
    page: 1,
    hasMore: false,
    totalCount: 0,
  );

  @override
  Future<CreatorContentPage<CreatorVideo>> loadCollectionVideos(
    int ownerMid,
    int collectionId, {
    int page = 1,
  }) async => const CreatorContentPage<CreatorVideo>(
    items: <CreatorVideo>[],
    page: 1,
    hasMore: false,
    totalCount: 0,
  );
}

class _FakeFavoriteAccountService extends BilibiliAccountDataService {
  @override
  Future<AccountDataPage<FavoriteVideo>> loadFavoriteVideos(
    int mediaId, {
    int page = 1,
  }) async {
    return AccountDataPage<FavoriteVideo>.success(
      items: <FavoriteVideo>[
        FavoriteVideo(
          bvid: 'BV1GJ411x7h7',
          title: '线性代数的几何直觉：矩阵乘法到底在做什么',
          coverUrl: '${_fixtureBase ?? 'https://fixture.invalid'}/cover-0.png',
          ownerName: '数学研习室',
          duration: Duration(minutes: 23, seconds: 18),
          partCount: 6,
          favoritedAt: null,
          playCount: 320000,
          danmakuCount: 1820,
          isAvailable: true,
        ),
        FavoriteVideo(
          bvid: 'BV1Q541167Qg',
          title: '从零实现番茄钟：布局、状态与通知',
          coverUrl: '${_fixtureBase ?? 'https://fixture.invalid'}/cover-1.png',
          ownerName: '一起慢慢学',
          duration: Duration(minutes: 41, seconds: 7),
          partCount: 1,
          favoritedAt: null,
          playCount: 98000,
          danmakuCount: 530,
          isAvailable: true,
        ),
        FavoriteVideo(
          bvid: 'BV1xx411c7mD',
          title: '缺少封面的历史收藏条目占位样式',
          coverUrl: '',
          ownerName: '旧频道存档',
          duration: Duration(minutes: 7, seconds: 45),
          partCount: 2,
          favoritedAt: null,
          playCount: 12000,
          danmakuCount: 45,
          isAvailable: true,
        ),
        FavoriteVideo(
          bvid: 'BV1abcdef12',
          title: '已失效视频保留收藏记录',
          coverUrl: '${_fixtureBase ?? 'https://fixture.invalid'}/cover-4.png',
          ownerName: '已注销用户',
          duration: Duration(minutes: 12, seconds: 3),
          partCount: 1,
          favoritedAt: null,
          playCount: 5000,
          danmakuCount: 12,
          isAvailable: false,
        ),
      ],
      page: page,
      hasMore: false,
      totalCount: 4,
    );
  }
}

/// 提供白色背景的假 WebView 控制器与视图替身，并记录 setBackgroundColor。
class _CaptureWebViewPlatform extends WebViewPlatform {
  final List<_CaptureWebViewController> controllers =
      <_CaptureWebViewController>[];

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) {
    final controller = _CaptureWebViewController(params);
    controllers.add(controller);
    return controller;
  }

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) => _CaptureNavigationDelegate(params);

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) => _CaptureWebViewWidget(params);
}

class _CaptureWebViewController extends PlatformWebViewController {
  _CaptureWebViewController(super.params) : super.implementation();
  final List<Color> backgroundColors = <Color>[];
  PlatformNavigationDelegate? delegate;

  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {}

  @override
  Future<void> setBackgroundColor(Color color) async {
    backgroundColors.add(color);
  }

  @override
  Future<String?> getUserAgent() async => 'TestWebView';

  @override
  Future<void> setUserAgent(String? value) async {}

  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate value,
  ) async => delegate = value;

  @override
  Future<void> loadRequest(LoadRequestParams params) async {
    (delegate as _CaptureNavigationDelegate).onProgress?.call(100);
  }
}

class _CaptureNavigationDelegate extends PlatformNavigationDelegate {
  _CaptureNavigationDelegate(super.params) : super.implementation();
  ProgressCallback? onProgress;

  @override
  Future<void> setOnNavigationRequest(
    NavigationRequestCallback callback,
  ) async {}

  @override
  Future<void> setOnPageStarted(PageEventCallback callback) async {}

  @override
  Future<void> setOnPageFinished(PageEventCallback callback) async {}

  @override
  Future<void> setOnProgress(ProgressCallback callback) async =>
      onProgress = callback;

  @override
  Future<void> setOnWebResourceError(WebResourceErrorCallback callback) async {}
}

class _CaptureWebViewWidget extends PlatformWebViewWidget {
  _CaptureWebViewWidget(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    key: Key('login-webview'),
    color: AppMediaPalette.webViewBackground,
  );
}

/// 恢复真实 HttpClient，使回环夹具服务器可被 ImageResourceCache 访问。
class _RealNetwork extends HttpOverrides {}

HttpServer? _fixtureHttpServer;
String? _fixtureBase;
HttpOverrides? _previousHttpOverrides;

Future<String> _startFixtureServer(Map<String, List<int>> files) async {
  _previousHttpOverrides ??= HttpOverrides.current;
  HttpOverrides.global = _RealNetwork();
  await _fixtureHttpServer?.close(force: true);
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  _fixtureHttpServer = server;
  _fixtureBase = 'http://127.0.0.1:${server.port}';
  server.listen((HttpRequest req) async {
    req.response.headers.contentType = ContentType('application', 'json');
    req.response.headers.set('cache-control', 'max-age=3600');
    final path = req.uri.path;
    if (files.containsKey(path)) {
      req.response.headers.contentType = ContentType('image', 'png');
      req.response.add(files[path]!);
    } else if (path == '/x/passport-login/web/qrcode/generate') {
      req.response.write(
        '{"code":0,"data":{"url":"https://passport.bilibili.com/login/scan?fixture=1","qrcode_key":"fixture-qr-key-0123456789"}}',
      );
    } else if (path == '/x/passport-login/web/qrcode/poll') {
      req.response.write('{"code":0,"data":{"code":86101,"message":"未扫码"}}');
    } else {
      req.response.statusCode = 404;
      req.response.write('{"code":-404}');
    }
    await req.response.close();
  });
  return _fixtureBase!;
}

Future<void> _stopFixtureServer() async {
  await _fixtureHttpServer?.close(force: true);
  _fixtureHttpServer = null;
  _fixtureBase = null;
  HttpOverrides.global = _previousHttpOverrides;
  _previousHttpOverrides = null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
    final String cacheRoot = Directory.systemTemp
        .createTempSync('focubili_cap_')
        .path;
    messenger.setMockMethodCallHandler(pathChannel, (call) async => cacheRoot);
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(pathChannel, null);
  });

  group('AppMediaPalette 对比度与常量（常驻断言）', () {
    test('封面角标在白底合成后的文字对比度不低于 4.5', () {
      for (final Color background in <Color>[
        AppMediaPalette.badge,
        AppMediaPalette.badgeSoft,
        AppMediaPalette.scrim,
      ]) {
        final Color onWhite = _composite(
          background,
          AppMediaPalette.qrBackground,
        );
        expect(
          _contrastRatio(AppMediaPalette.onMedia, onWhite),
          greaterThanOrEqualTo(4.5),
        );
      }
    });

    test('二维码黑白底、占位圆角与 WebView 白色底固定不随主题变化', () {
      expect(
        _contrastRatio(
          AppMediaPalette.qrForeground,
          AppMediaPalette.qrBackground,
        ),
        greaterThan(15),
      );
      expect(AppMediaPalette.qrBackground, const Color(0xFFFFFFFF));
      expect(AppMediaPalette.webViewBackground, const Color(0xFFFFFFFF));
      expect(
        AppMediaPalette.badgeRadius,
        const BorderRadius.all(Radius.circular(6)),
      );
    });
  });

  testWidgets('个人中心 ProfilePage 明暗主题与 raised 账号摘要卡', (
    WidgetTester tester,
  ) async {
    if (!_captureEnabled) return;
    await _loadReviewFonts(tester);
    await tester.runAsync(() async {
      await _startFixtureServer(<String, List<int>>{
        '/avatar.png': await _renderCover(160, 160, 3),
      });
    });
    addTearDown(() => tester.runAsync(_stopFixtureServer));
    _setViewport(tester, const Size(390, 844));

    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final GlobalKey key = GlobalKey();
      await _pumpWithImages(
        tester,
        _reviewHost(
          key: key,
          themeMode: mode,
          home: ProfilePage(
            authService: _AccountFixture(),
            layoutService: DashboardLayoutService(),
          ),
        ),
      );
      expect(find.byKey(const Key('profile-account-card')), findsOneWidget);
      expect(find.text('光影学习日记'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _capture(
        tester,
        key,
        mode == ThemeMode.light ? 'profile-light' : 'profile-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('玻璃确认弹窗 60% 最大高度、滚动与背景模糊明暗截图', (WidgetTester tester) async {
    if (!_captureEnabled) return;
    await _loadReviewFonts(tester);
    _setViewport(tester, const Size(390, 844));
    final String longText = List<String>.generate(
      18,
      (int i) =>
          '第 ${i + 1} 条说明：清理只会移除已下载的临时封面与预览缩略图，不会删除你的学习笔记、观看记录或登录状态。重新打开视频时会按需重新加载。',
    ).join('\n\n');

    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(
        _reviewHost(
          key: key,
          themeMode: mode,
          home: Scaffold(
            appBar: AppBar(title: const Text('存储空间与缓存')),
            body: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                Positioned(
                  top: 30,
                  left: 16,
                  right: 90,
                  height: 150,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF48FB1).withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                ),
                Positioned(
                  top: 150,
                  right: 12,
                  left: 70,
                  height: 170,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF64B5F6).withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                ),
                Positioned(
                  top: 290,
                  left: 40,
                  height: 130,
                  width: 280,
                  child: Container(
                    color: const Color(0xFFFFD54F).withValues(alpha: 0.8),
                  ),
                ),
                ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                  itemCount: 12,
                  itemBuilder: (BuildContext context, int index) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text('缓存分组 ${index + 1} · 128 MB'),
                      ),
                    ),
                  ),
                ),
                Center(
                  child: Builder(
                    builder: (BuildContext context) => FilledButton(
                      key: const Key('open-glass-dialog'),
                      onPressed: () => showAppGlassDialog<void>(
                        context: context,
                        builder: (BuildContext dialogContext) =>
                            AppGlassAlertDialog(
                              title: '清理临时图片缓存',
                              content: longText,
                              scrollable: true,
                              actions: <Widget>[
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(dialogContext).pop(),
                                  child: const Text('稍后'),
                                ),
                                FilledButton(
                                  onPressed: () =>
                                      Navigator.of(dialogContext).pop(),
                                  child: const Text('确认清理'),
                                ),
                              ],
                            ),
                      ),
                      child: const Text('打开玻璃弹窗'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await _pumpFrames(tester);
      await tester.tap(find.byKey(const Key('open-glass-dialog')));
      await _pumpFrames(tester);

      expect(find.byType(AppGlassAlertDialog), findsOneWidget);
      expect(find.byType(BackdropFilter), findsWidgets);
      final Finder scroll = find.descendant(
        of: find.byType(AppGlassDialog),
        matching: find.byType(SingleChildScrollView),
      );
      expect(scroll, findsOneWidget);
      expect(
        tester.getSize(scroll).height,
        closeTo(844 * AppSizeRaw.dialogScrollMaxHeightFactor, 1),
      );
      expect(tester.takeException(), isNull);
      await _capture(
        tester,
        key,
        mode == ThemeMode.light ? 'glass-dialog-light' : 'glass-dialog-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('用户主页资料头、titleLarge 统计与大字号溢出检查', (WidgetTester tester) async {
    if (!_captureEnabled) return;
    await _loadReviewFonts(tester);
    await tester.runAsync(() async {
      await _startFixtureServer(<String, List<int>>{
        for (var i = 0; i < 5; i++)
          '/cover-$i.png': await _renderCover(480, 270, i),
        '/avatar.png': await _renderCover(160, 160, 4),
      });
    });
    addTearDown(() => tester.runAsync(_stopFixtureServer));

    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final WatchHistoryService history = WatchHistoryService(
        preferencesLoader: () async => prefs,
      );
      await history.record(
        WatchHistoryEntry(
          bvid: 'BV1GJ411x7h7',
          title: '从硬编码颜色到语义令牌：一次完整迁移记录',
          ownerName: '界面研习社',
          lastPartTitle: '第一P',
          lastPartPageNumber: 1,
          watchedAt: DateTime(2026, 7, 16),
          lastPosition: const Duration(minutes: 12, seconds: 34),
        ),
      );
      _setViewport(tester, const Size(390, 844));
      final GlobalKey key = GlobalKey();
      await _pumpWithImages(
        tester,

        _reviewHost(
          key: key,
          themeMode: mode,
          home: UserProfilePage(
            mid: 7788,
            publicContentService: _FakePublicContentService(),
            interactionService: _FakeInteractionService(),
            videoService: _FakeVideoService(),
            watchHistoryService: history,
          ),
        ),
      );
      expect(find.byKey(const Key('creator-profile-header')), findsOneWidget);
      final SliverAppBar appBar = tester.widget<SliverAppBar>(
        find.byKey(const Key('creator-profile-app-bar')),
      );
      expect(appBar.expandedHeight, greaterThanOrEqualTo(248));
      expect(find.text('12集'), findsOneWidget);
      expect(find.text('上次看过 12:34'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _capture(
        tester,
        key,
        mode == ThemeMode.light ? 'user-profile-light' : 'user-profile-dark',
      );

      await tester.drag(
        find.byKey(const Key('creator-video-list')),
        const Offset(0, -150),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
      await _capture(
        tester,
        key,
        mode == ThemeMode.light
            ? 'user-profile-videos-light'
            : 'user-profile-videos-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }

    // 320px 宽 + 180% 字号：资料头与统计行不得溢出。
    SharedPreferences.setMockInitialValues(<String, Object>{});
    _setViewport(tester, const Size(320, 850));
    final GlobalKey narrowKey = GlobalKey();
    await tester.pumpWidget(
      _reviewHost(
        key: narrowKey,
        themeMode: ThemeMode.light,
        textScale: 1.8,
        home: UserProfilePage(
          mid: 7788,
          publicContentService: _FakePublicContentService(),
          interactionService: _FakeInteractionService(),
          videoService: _FakeVideoService(),
        ),
      ),
    );
    await _pumpFrames(tester);
    expect(find.byKey(const Key('creator-profile-header')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _capture(tester, narrowKey, 'user-profile-large-text-320');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('收藏视频列表封面角标与占位图标明暗截图', (WidgetTester tester) async {
    if (!_captureEnabled) return;
    await _loadReviewFonts(tester);
    await tester.runAsync(() async {
      await _startFixtureServer(<String, List<int>>{
        for (var i = 0; i < 5; i++)
          '/cover-$i.png': await _renderCover(320, 200, i + 1),
      });
    });
    addTearDown(() => tester.runAsync(_stopFixtureServer));
    _setViewport(tester, const Size(390, 844));

    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final GlobalKey key = GlobalKey();
      await _pumpWithImages(
        tester,

        _reviewHost(
          key: key,
          themeMode: mode,
          home: FavoriteVideosPage(
            folder: const FavoriteFolder(
              mediaId: 1001,
              title: '设计系统与几何思维',
              coverUrl: '',
              mediaCount: 4,
              isAvailable: true,
            ),
            accountDataService: _FakeFavoriteAccountService(),
            bilibiliService: _FakeVideoService(),
          ),
        ),
      );
      expect(find.byKey(const Key('favorite-videos-list')), findsOneWidget);
      expect(find.text('23:18'), findsOneWidget);
      expect(find.text('共 6 P'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _capture(
        tester,
        key,
        mode == ThemeMode.light
            ? 'favorite-videos-light'
            : 'favorite-videos-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('登录二维码页白底、黑前景与占位状态明暗截图', (WidgetTester tester) async {
    if (!_captureEnabled) return;
    await _loadReviewFonts(tester);
    final HttpOverrides? previous = HttpOverrides.current;
    HttpOverrides.global = _QrHttpOverrides();
    addTearDown(() => HttpOverrides.global = previous);
    _setViewport(tester, const Size(390, 844));

    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(
        _reviewHost(
          key: key,
          themeMode: mode,
          home: LoginPage(
            platformServices: PlatformServices.forPlatform(AppPlatform.windows),
          ),
        ),
      );
      await _pumpFrames(tester);
      await tester.tap(find.text('打开 B 站扫码登录'));
      await tester.pump();
      for (var i = 0; i < 30; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump(const Duration(milliseconds: 30));
        if (find
            .byKey(const Key('bilibili-login-qr-code'))
            .evaluate()
            .isNotEmpty) {
          break;
        }
      }
      await _pumpFrames(tester);
      expect(find.text('使用手机 B 站 App 扫码'), findsOneWidget);
      expect(find.byKey(const Key('bilibili-login-qr-code')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _capture(
        tester,
        key,
        mode == ThemeMode.light ? 'login-qr-light' : 'login-qr-dark',
        settle: false,
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
    }
  });

  testWidgets(
    'WebView 官方登录页配置白色底（测试替身渲染）明暗截图',
    (WidgetTester tester) async {
      if (!_captureEnabled) return;
      await _loadReviewFonts(tester);
      final WebViewPlatform? originalPlatform = WebViewPlatform.instance;
      late _CaptureWebViewPlatform platform;
      const channel = MethodChannel('com.focubili.app/device_status');
      platform = _CaptureWebViewPlatform();
      WebViewPlatform.instance = platform;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            channel,
            (_) async => <String, Object>{'providerAvailable': true},
          );
      addTearDown(() {
        if (originalPlatform != null) {
          WebViewPlatform.instance = originalPlatform;
        }
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });
      _setViewport(tester, const Size(390, 844));

      for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
        final GlobalKey key = GlobalKey();
        await tester.pumpWidget(
          _reviewHost(
            key: key,
            themeMode: mode,
            home: const OfficialWebLoginPage(),
          ),
        );
        await _pumpFrames(tester);
        expect(platform.controllers, isNotEmpty);
        expect(find.text('登录网页暂时不可用'), findsNothing);
        expect(find.text('正在准备登录网页…'), findsNothing);
        expect(platform.controllers.last.backgroundColors, <Color>[
          AppMediaPalette.webViewBackground,
        ]);
        expect(find.byKey(const Key('login-webview')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await _capture(
          tester,
          key,
          mode == ThemeMode.light ? 'web-login-light' : 'web-login-dark',
        );
        await tester.pumpWidget(const SizedBox());
      }
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );
}
