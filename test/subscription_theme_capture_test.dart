import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focubili/features/subscriptions/subscription_feed_tile.dart';
import 'package:focubili/features/subscriptions/subscription_history_page.dart';
import 'package:focubili/features/subscriptions/subscription_introduction.dart';
import 'package:focubili/features/subscriptions/subscription_updates_page.dart';
import 'package:focubili/models/subscription.dart';
import 'package:focubili/services/bilibili_public_content_service.dart';
import 'package:focubili/services/dashboard_layout_service.dart';
import 'package:focubili/services/subscription_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'subscription_background_test.dart' show AtomicSnapshots;
import 'subscription_compact_ui_test.dart' show loadBetaReviewFonts, uiFixture;
import 'subscription_performance_probe_test.dart' show feedFixtureClock;
import 'support/subscription_public_pages.dart';
import 'support/app_test_harness.dart';

const bool _captureEnabled = String.fromEnvironment('BETA3_CAPTURE_DIR') != '';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
    final String cacheRoot = Directory.systemTemp
        .createTempSync('sub_cap_')
        .path;
    messenger.setMockMethodCallHandler(pathChannel, (call) async => cacheRoot);
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(pathChannel, null);
  });

  Widget Function(BuildContext, Widget?) reviewBuilder(double textScale) {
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
            chipTheme: theme.chipTheme.copyWith(
              labelStyle: (theme.chipTheme.labelStyle ?? const TextStyle())
                  .copyWith(
                    fontFamily: 'BetaReview',
                    fontFamilyFallback: const <String>['BetaReview'],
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

  Widget host({
    required GlobalKey key,
    required Widget home,
    required ThemeMode mode,
    double textScale = 1,
  }) => RepaintBoundary(
    key: key,
    child: appTestApp(
      debugShowCheckedModeBanner: false,
      themeMode: mode,
      builder: reviewBuilder(textScale),
      home: home,
    ),
  );

  Future<void> settleFrames(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
    const directory = String.fromEnvironment('BETA3_CAPTURE_DIR');
    if (directory.isEmpty) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory(directory).create(recursive: true);
      await File(
        '$directory/$name.png',
      ).writeAsBytes(png!.buffer.asUint8List());
      image.dispose();
    });
  }

  void setViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
  }

  Future<SubscriptionService> makeService(WidgetTester tester) async {
    final store = AtomicSnapshots()..value = uiFixture();
    final service = SubscriptionService(
      snapshotStore: store,
      clock: () => feedFixtureClock,
    );
    addTearDown(service.dispose);
    await service.initialize();
    return service;
  }

  testWidgets('订阅更新流列表页无玻璃且卡片圆角明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    final service = await makeService(tester);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: SubscriptionUpdatesPage(service: service),
        ),
      );
      await settleFrames(tester);
      expect(find.byType(SubscriptionFeedTile), findsWidgets);
      expect(
        find.descendant(
          of: find.byType(SubscriptionFeedTile),
          matching: find.byType(BackdropFilter),
        ),
        findsNothing,
        reason: '订阅列表项内不得使用玻璃模糊',
      );
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light ? 'sub-feed-light' : 'sub-feed-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('订阅源管理页与来源辉光明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    final service = await makeService(tester);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: SubscriptionSettingsPage(service: service),
        ),
      );
      await settleFrames(tester);
      expect(find.text('数学与日常'), findsWidgets);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light ? 'sub-sources-light' : 'sub-sources-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('删除订阅源确认弹窗走玻璃且背景模糊明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    final service = await makeService(tester);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: SubscriptionSettingsPage(service: service),
        ),
      );
      await settleFrames(tester);
      final first = find.byKey(const ValueKey('subscription-source-creator:1'));
      await tester.scrollUntilVisible(first, 250);
      await settleFrames(tester);
      await tester.longPress(first);
      await settleFrames(tester);
      await tester.tap(find.byTooltip('全选'));
      await settleFrames(tester);
      await tester.tap(find.byTooltip('删除所选'));
      await settleFrames(tester);
      expect(find.text('删除订阅源'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsWidgets);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light
            ? 'sub-delete-dialog-light'
            : 'sub-delete-dialog-dark',
      );
      await tester.tap(find.widgetWithText(TextButton, '取消'));
      await settleFrames(tester);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('订阅历史页时间线与卡片明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    final api = PublicPages(4);
    final service = SubscriptionService(
      contentService: BilibiliHttpPublicContentService(requestJson: api.call),
    );
    addTearDown(service.dispose);
    await service.initialize();
    final source = service.sources.isNotEmpty
        ? service.sources.first
        : const SubscriptionSource(
            kind: SubscriptionKind.creator,
            mid: 1,
            name: '数学与日常 · 完整系列课程',
            token: '1',
          );
    await service.addSource(source);
    await service.startHistory(source.key);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: SubscriptionHistoryPage(service: service, source: source),
        ),
      );
      await settleFrames(tester);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light ? 'sub-history-light' : 'sub-history-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('添加订阅源输入弹窗保持不透明AlertDialog明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    final service = await makeService(tester);
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: SubscriptionSettingsPage(service: service),
        ),
      );
      await settleFrames(tester);
      await tester.tap(find.text('添加 UP 主或 UGC 合集').first);
      await settleFrames(tester);
      expect(find.text('添加订阅源'), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);
      expect(tester.takeException(), isNull);
      await capture(
        tester,
        key,
        mode == ThemeMode.light
            ? 'sub-add-dialog-light'
            : 'sub-add-dialog-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('开启焦点订阅引导页与玻璃确认弹窗明暗截图', (tester) async {
    if (!_captureEnabled) return;
    await loadBetaReviewFonts(tester);
    setViewport(tester);
    final service = SubscriptionService(
      snapshotStore: AtomicSnapshots(),
      clock: () => feedFixtureClock,
    );
    addTearDown(service.dispose);
    await service.initialize();
    final layouts = DashboardLayoutService();
    for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          key: key,
          mode: mode,
          home: Scaffold(
            appBar: AppBar(title: const Text('我的 · 焦点订阅引导')),
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: SubscriptionIntroduction(
                service: service,
                layoutService: layouts,
                onEnabled: () {},
              ),
            ),
          ),
        ),
      );
      await settleFrames(tester);
      if (find.text('新增焦点订阅').evaluate().isNotEmpty) {
        await tester.tap(find.text('新增焦点订阅'));
        await settleFrames(tester);
        expect(find.text('开启焦点订阅？'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsWidgets);
        expect(tester.takeException(), isNull);
      }
      await capture(
        tester,
        key,
        mode == ThemeMode.light
            ? 'sub-intro-dialog-light'
            : 'sub-intro-dialog-dark',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });
}
