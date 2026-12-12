import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/features/splash/splash_handwriting.dart';
import 'package:focubili/features/splash/splash_screen.dart';

void main() {
  testWidgets('启动页绘制手写动画而不是静态图', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    // 手写动画是一块 CustomPaint，不再有图片组件。
    expect(find.byKey(const Key('splash-handwriting')), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('书写动画会持续推进直到写完', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    await tester.pump(const Duration(milliseconds: 200));
    final CustomPaint early = tester.widget<CustomPaint>(
      find.byKey(const Key('splash-handwriting')),
    );
    final double earlyProgress =
        (early.painter! as SplashHandwritingPainter).progress;

    await tester.pump(const Duration(milliseconds: 1200));
    final CustomPaint late = tester.widget<CustomPaint>(
      find.byKey(const Key('splash-handwriting')),
    );
    final double lateProgress =
        (late.painter! as SplashHandwritingPainter).progress;

    expect(earlyProgress, lessThan(1));
    expect(lateProgress, greaterThan(earlyProgress));
    expect(tester.takeException(), isNull);
  });

  testWidgets('深色模式同样能完成首帧绘制', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: Brightness.dark),
        home: const SplashScreen(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('splash-handwriting')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('启动门控至少展示书写与停留时长', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SplashGate(
          warmUp: _fastWarmUp,
          child: Scaffold(body: Text('主界面')),
        ),
      ),
    );

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('主界面'), findsNothing);

    // 预热很快完成，但书写动画未结束前仍停留在启动页。
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(SplashScreen), findsOneWidget);

    // 走满书写（1600ms）+ 停留（400ms）后进入主界面。
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('主界面'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('资源加载完成前保持启动页', (WidgetTester tester) async {
    final Completer<void> pending = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        home: SplashGate(
          warmUp: () => pending.future,
          child: const Scaffold(body: Text('主界面')),
        ),
      ),
    );

    // 动画早已播完，但资源仍未就绪，主界面不得提前出现。
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('主界面'), findsNothing);

    pending.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('主界面'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('资源加载超时后仍进入主界面', (WidgetTester tester) async {
    final Completer<void> pending = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        home: SplashGate(
          warmUp: () => pending.future,
          child: const Scaffold(body: Text('主界面')),
        ),
      ),
    );

    expect(find.text('主界面'), findsNothing);

    // 预热一直不返回时，超时兜底应放行主界面而不是永久停留。
    await tester.pump(const Duration(seconds: 9));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('主界面'), findsOneWidget);
    expect(tester.takeException(), isNull);
    pending.complete();
  });

  testWidgets('关闭启动页时直接显示主界面', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SplashGate(enabled: false, child: Scaffold(body: Text('主界面'))),
      ),
    );

    expect(find.text('主界面'), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
  });

  test('手写笔顺覆盖整个单词且可分段截取', () {
    final List<Stroke> strokes = SplashHandwriting.strokes;

    // 六个字母共至少六笔，i 的点单独一笔。
    expect(strokes.length, greaterThanOrEqualTo(7));
    expect(strokes.every((Stroke stroke) => stroke.length > 0), isTrue);
    expect(SplashHandwriting.wordWidth, greaterThan(0));

    // 每笔都能按弧长截取：0 为空，超过总长返回全部。
    final Stroke first = strokes.first;
    expect(first.take(0), isEmpty);
    expect(first.take(first.length).length, first.points.length);
    expect(first.take(first.length * 2).length, first.points.length);

    // 半程截取得到的点少于完整笔画。
    final List<Offset> half = first.take(first.length * 0.5);
    expect(half.length, greaterThan(1));
    expect(half.length, lessThan(first.points.length));
  });
}

/// 模拟很快完成的本地预热任务。
Future<void> _fastWarmUp() async {
  await Future<void>.delayed(const Duration(milliseconds: 20));
}
