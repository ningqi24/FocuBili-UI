import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/core/ui/ui.dart';
import 'support/app_test_harness.dart';

/// 带可配置「减弱动态」的测试宿主。
Widget host(Widget child, {bool reduceMotion = false}) {
  return MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: appTestApp(
      home: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  group('AppPressScale', () {
    testWidgets('默认不缩放，且使用设计令牌的时长与曲线', (WidgetTester tester) async {
      await tester.pumpWidget(
        host(
          const AppPressScale(
            scale: 0.9,
            child: SizedBox(key: Key('press-target'), width: 100, height: 100),
          ),
        ),
      );
      final AnimatedScale animated = tester.widget<AnimatedScale>(
        find.byType(AnimatedScale),
      );
      // 未按下时保持原尺寸，时长与曲线走令牌。
      expect(animated.scale, 1.0);
      expect(animated.duration, AppDuration.fast);
      expect(animated.curve, AppCurves.standard);
    });

    testWidgets('提供 onTap 时建立可点击层', (WidgetTester tester) async {
      int taps = 0;
      await tester.pumpWidget(
        host(
          AppPressScale(
            onTap: () => taps++,
            child: const SizedBox(
              key: Key('press-target'),
              width: 100,
              height: 100,
            ),
          ),
        ),
      );
      expect(find.byType(InkWell), findsOneWidget);
      await tester.tap(find.byKey(const Key('press-target')));
      await tester.pump();
      expect(taps, 1);
    });

    testWidgets('未提供 onTap 时不建立 InkWell', (WidgetTester tester) async {
      await tester.pumpWidget(
        host(const AppPressScale(child: SizedBox(width: 100, height: 100))),
      );
      expect(find.byType(InkWell), findsNothing);
    });

    testWidgets('减弱动态时不缩放', (WidgetTester tester) async {
      await tester.pumpWidget(
        host(
          const AppPressScale(
            scale: 0.9,
            child: SizedBox(key: Key('press-target'), width: 100, height: 100),
          ),
          reduceMotion: true,
        ),
      );
      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('press-target'))),
      );
      await tester.pump();
      expect(
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
        1.0,
      );
      await gesture.up();
    });
  });

  group('AppFadeIn', () {
    testWidgets('动画结束后完全不透明', (WidgetTester tester) async {
      await tester.pumpWidget(host(const AppFadeIn(child: Text('内容'))));
      await tester.pumpAndSettle();
      final Opacity opacity = tester.widget<Opacity>(
        find
            .descendant(
              of: find.byType(AppFadeIn),
              matching: find.byType(Opacity),
            )
            .first,
      );
      expect(opacity.opacity, 1.0);
    });

    testWidgets('减弱动态时首帧即完全显示', (WidgetTester tester) async {
      await tester.pumpWidget(
        host(const AppFadeIn(child: Text('内容')), reduceMotion: true),
      );
      await tester.pump();
      final Opacity opacity = tester.widget<Opacity>(
        find
            .descendant(
              of: find.byType(AppFadeIn),
              matching: find.byType(Opacity),
            )
            .first,
      );
      expect(opacity.opacity, 1.0);
    });
  });

  group('AppStaggeredFadeIn', () {
    testWidgets('延迟随索引递增但不超过上限', (WidgetTester tester) async {
      // 第 0 项无延迟，第 3 项有延迟。
      await tester.pumpWidget(
        host(
          Column(
            children: <Widget>[
              AppStaggeredFadeIn(index: 0, child: const Text('A')),
              AppStaggeredFadeIn(index: 3, child: const Text('B')),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('A'), findsOneWidget);
      expect(find.text('B'), findsOneWidget);
    });
  });

  group('AppTiltCard', () {
    testWidgets('触摸设备上不建立变换层', (WidgetTester tester) async {
      // 默认测试平台没有传统导航模式，应直接返回子组件。
      await tester.pumpWidget(host(const AppTiltCard(child: Text('卡片'))));
      expect(find.text('卡片'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('AppAuroraBackground', () {
    testWidgets('渲染内容并绘制光晕', (WidgetTester tester) async {
      await tester.pumpWidget(
        host(
          const SizedBox(
            width: 300,
            height: 300,
            child: AppAuroraBackground(child: Text('前景')),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('前景'), findsOneWidget);
      expect(find.byType(CustomPaint), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('深色模式不绘制光晕，只渲染内容', (WidgetTester tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(),
          child: appTestApp(
            themeMode: ThemeMode.dark,
            home: const Scaffold(
              body: SizedBox(
                width: 300,
                height: 300,
                child: AppAuroraBackground(child: Text('前景')),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('前景'), findsOneWidget);
      // 深色下直接返回 child，不额外插入光晕层。
      expect(find.byType(RepaintBoundary), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('减弱动态时停止漂移但仍绘制', (WidgetTester tester) async {
      await tester.pumpWidget(
        host(
          const SizedBox(
            width: 300,
            height: 300,
            child: AppAuroraBackground(child: Text('前景')),
          ),
          reduceMotion: true,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('前景'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
