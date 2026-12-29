import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/core/ui/ui.dart';
import 'package:focubili/theme/app_theme.dart';
import 'support/app_test_harness.dart';

/// 读取当前主题的语义令牌，供断言直接比对。
AppSemanticTokens _tokensOf(WidgetTester tester) {
  final BuildContext context = tester.element(find.byType(Scaffold).first);
  return context.tokens;
}

void main() {
  group('AppGlass', () {
    testWidgets('按角色使用语义模糊、染色与发丝线', (WidgetTester tester) async {
      for (final AppGlassRole role in AppGlassRole.values) {
        await tester.pumpWidget(
          appTestApp(
            home: Scaffold(
              body: AppGlass(role: role, child: const Text('玻璃内容')),
            ),
          ),
        );
        final AppSemanticTokens tokens = _tokensOf(tester);
        final AppSemanticGlass glass = tokens.glass;
        expect(find.text('玻璃内容'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsOneWidget);
        final DecoratedBox box = tester.widget<DecoratedBox>(
          find.descendant(
            of: find.byType(AppGlass),
            matching: find.byType(DecoratedBox),
          ),
        );
        final BoxDecoration decoration = box.decoration as BoxDecoration;
        final Color expectedTint = switch (role) {
          AppGlassRole.bar => glass.barTint,
          AppGlassRole.overlay => glass.overlayTint,
          AppGlassRole.card => glass.cardTint,
        };
        expect(decoration.color, expectedTint);
        expect(
          decoration.border,
          Border.all(color: glass.hairline, width: glass.hairlineWidth),
        );
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('减弱透明度时退化为不透明表面并关闭模糊', (WidgetTester tester) async {
      await tester.pumpWidget(
        appTestApp(
          builder: (BuildContext context, Widget? child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(accessibleNavigation: true),
            child: child!,
          ),
          home: const Scaffold(
            body: AppGlass(role: AppGlassRole.card, child: Text('玻璃内容')),
          ),
        ),
      );
      final AppSemanticTokens tokens = _tokensOf(tester);
      expect(find.byType(BackdropFilter), findsNothing);
      final DecoratedBox box = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(AppGlass),
          matching: find.byType(DecoratedBox),
        ),
      );
      final BoxDecoration decoration = box.decoration as BoxDecoration;
      expect(decoration.color, tokens.colors.surfaceCard);
      expect(tester.takeException(), isNull);
    });
  });

  group('AppGlassDialog', () {
    testWidgets('showAppGlassDialog 使用玻璃面板与语义遮罩', (WidgetTester tester) async {
      await tester.pumpWidget(
        appTestApp(
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) => TextButton(
                onPressed: () => showAppGlassDialog<void>(
                  context: context,
                  builder: (_) => const Text('弹窗内容'),
                ),
                child: const Text('打开'),
              ),
            ),
          ),
        ),
      );
      final AppSemanticTokens tokens = _tokensOf(tester);
      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      expect(find.text('弹窗内容'), findsOneWidget);
      expect(find.byType(AppGlassDialog), findsOneWidget);
      expect(find.byType(AppGlass), findsOneWidget);
      final Dialog dialog = tester.widget<Dialog>(find.byType(Dialog));
      expect(dialog.backgroundColor, AppPalette.transparent);
      expect(dialog.elevation, 0);
      final ModalBarrier barrier = tester.widget<ModalBarrier>(
        find.byType(ModalBarrier).last,
      );
      expect(barrier.color, tokens.colors.scrim);
      expect(tester.takeException(), isNull);
    });
  });

  group('AppGlassAlertDialog', () {
    testWidgets('可滚动正文最大高度为屏高 0.6 且保留玻璃模糊', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        appTestApp(
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) => TextButton(
                onPressed: () => showAppGlassDialog<void>(
                  context: context,
                  builder: (BuildContext dialogContext) => AppGlassAlertDialog(
                    title: '清空缓存',
                    content: List<String>.generate(
                      30,
                      (int index) => '第 ${index + 1} 行缓存说明文字，用于验证长正文滚动区域。',
                    ).join('\n'),
                    scrollable: true,
                    actions: <Widget>[
                      TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        child: const Text('取消'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        child: const Text('确认'),
                      ),
                    ],
                  ),
                ),
                child: const Text('打开'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      final AppSemanticTokens tokens = tester
          .element(find.byType(AppGlassAlertDialog))
          .tokens;
      expect(tokens.sizes.dialogScrollMaxHeightFactor, 0.6);
      expect(find.byType(AppGlassDialog), findsOneWidget);
      expect(find.byType(AppGlass), findsOneWidget);
      expect(find.byType(BackdropFilter), findsOneWidget);
      final Finder scroll = find.descendant(
        of: find.byType(AppGlassDialog),
        matching: find.byType(SingleChildScrollView),
      );
      expect(scroll, findsOneWidget);
      final Finder constraintFinder = find.ancestor(
        of: scroll,
        matching: find.byType(ConstrainedBox),
      );
      final List<double> finiteMaxHeights = tester
          .widgetList<ConstrainedBox>(constraintFinder)
          .map((ConstrainedBox box) => box.constraints.maxHeight)
          .where((double height) => height.isFinite)
          .toList();
      expect(finiteMaxHeights, isNotEmpty);
      expect(
        finiteMaxHeights.any((double h) => (h - 844 * 0.6).abs() < 0.01),
        isTrue,
        reason: 'maxHeight list: $finiteMaxHeights',
      );
      expect(tester.takeException(), isNull);
    });
    testWidgets('窄屏 360x720 + 2.5 倍字号 + 长标题与多行按钮不溢出且正文不超过 60% 屏高', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(360, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        appTestApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2.5)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) => TextButton(
                onPressed: () => showAppGlassDialog<void>(
                  context: context,
                  barrierDismissible: false,
                  builder: (BuildContext dialogContext) => AppGlassAlertDialog(
                    title: '开启焦点订阅或系统后台定时检查权限说明',
                    scrollable: true,
                    content: List<String>.generate(
                      12,
                      (int index) => '第 ${index + 1} 条说明：调度会在后台按小时检查订阅内容。',
                    ).join('\n'),
                    actions: <Widget>[
                      TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        child: const Text('我不需要焦点订阅'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        child: const Text('好，开启焦点订阅'),
                      ),
                    ],
                  ),
                ),
                child: const Text('打开'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(AppGlassAlertDialog), findsOneWidget);
      final Finder scroll = find.descendant(
        of: find.byType(AppGlassDialog),
        matching: find.byType(SingleChildScrollView),
      );
      expect(scroll, findsOneWidget);
      expect(tester.getSize(scroll).height, lessThanOrEqualTo(720 * 0.6 + 0.5));
      expect(
        tester.getRect(find.byType(AppGlassDialog)).height,
        lessThanOrEqualTo(720),
      );
    });
  });

  group('AppGlassSheet', () {
    testWidgets('showAppGlassSheet 渲染玻璃弹层并回传结果', (WidgetTester tester) async {
      String? result;
      await tester.pumpWidget(
        appTestApp(
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) => TextButton(
                onPressed: () async {
                  result = await showAppGlassSheet<String>(
                    context: context,
                    builder: (BuildContext sheetContext) => TextButton(
                      onPressed: () => Navigator.of(sheetContext).pop('完成'),
                      child: const Text('确认'),
                    ),
                  );
                },
                child: const Text('打开弹层'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开弹层'));
      await tester.pumpAndSettle();
      expect(find.byType(AppGlassSheet), findsOneWidget);
      expect(find.byType(AppGlass), findsOneWidget);
      expect(find.text('确认'), findsOneWidget);
      await tester.tap(find.text('确认'));
      await tester.pumpAndSettle();
      expect(result, '完成');
      expect(find.byType(AppGlassSheet), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('可关闭拖拽手柄', (WidgetTester tester) async {
      await tester.pumpWidget(
        appTestApp(
          home: const Scaffold(
            body: AppGlassSheet(showDragHandle: false, child: Text('内容')),
          ),
        ),
      );
      expect(find.text('内容'), findsOneWidget);
      expect(find.byType(AppGlass), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('AppGlassScaffold', () {
    testWidgets('保留 Stack 叠放结构，顶栏在 body 之后绘制', (WidgetTester tester) async {
      await tester.pumpWidget(
        appTestApp(
          home: AppGlassScaffold(
            title: '专注',
            body: Builder(
              builder: (BuildContext context) =>
                  Text('顶部留白 ${AppGlassScaffold.barInset(context)}'),
            ),
          ),
        ),
      );
      final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.appBar, isNull);
      final Stack stack = tester.widget<Stack>(
        find
            .descendant(
              of: find.byType(AppGlassScaffold),
              matching: find.byType(Stack),
            )
            .first,
      );
      // body 的 Positioned.fill 在前，顶栏的 Positioned 在后，保证模糊能采样到 body。
      expect(stack.children, hasLength(2));
      expect(stack.children.first, isA<Positioned>());
      expect((stack.children.first as Positioned).child, isNotNull);
      expect(stack.children.last, isA<Positioned>());
      expect(
        find.descendant(
          of: find.byType(AppGlassScaffold),
          matching: find.byType(BackdropFilter),
        ),
        findsOneWidget,
      );
      final Text title = tester.widget<Text>(find.text('专注'));
      expect(title.style?.fontSize, _tokensOf(tester).sizes.barTitle);
      expect(tester.takeException(), isNull);
    });

    testWidgets('状态栏样式与 appBarTheme 一致', (WidgetTester tester) async {
      await tester.pumpWidget(
        appTestApp(
          themeMode: ThemeMode.dark,
          home: const AppGlassScaffold(title: '专注', body: SizedBox.shrink()),
        ),
      );
      final AppSemanticTokens tokens = _tokensOf(tester);
      final AnnotatedRegion<SystemUiOverlayStyle> region = tester
          .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
            find.descendant(
              of: find.byType(AppGlassScaffold),
              matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
            ),
          );
      expect(region.value, AppSystemUi.overlayStyle(tokens.brightness));
      expect(
        region.value,
        Theme.of(
          tester.element(find.byType(Scaffold)),
        ).appBarTheme.systemOverlayStyle,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('滚动前后状态栏 overlay style 保持稳定', (WidgetTester tester) async {
      // 模拟真实应用根组件外层已有的 AnnotatedRegion，验证顶栏叠加区域滚动时不抖动。
      await tester.pumpWidget(
        appTestApp(
          builder: (BuildContext context, Widget? child) =>
              AnnotatedRegion<SystemUiOverlayStyle>(
                value: AppTheme.systemOverlayStyle(
                  Theme.of(context).brightness,
                ),
                child: child ?? const SizedBox.shrink(),
              ),
          home: AppGlassScaffold(
            title: '专注',
            body: Builder(
              builder: (BuildContext context) => ListView.builder(
                padding: EdgeInsets.only(
                  top: AppGlassScaffold.barInset(context),
                ),
                itemCount: 40,
                itemBuilder: (_, int index) =>
                    SizedBox(height: 64, child: Text('列表项 $index')),
              ),
            ),
          ),
        ),
      );
      final AppSemanticTokens tokens = tester
          .element(find.byType(AppGlassScaffold))
          .tokens;
      final Finder regionFinder = find.descendant(
        of: find.byType(AppGlassScaffold),
        matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
      );
      SystemUiOverlayStyle currentStyle() => tester
          .widget<AnnotatedRegion<SystemUiOverlayStyle>>(regionFinder)
          .value;
      final SystemUiOverlayStyle before = currentStyle();
      expect(before, AppSystemUi.overlayStyle(tokens.brightness));
      expect(
        before,
        Theme.of(
          tester.element(find.byType(AppGlassScaffold)),
        ).appBarTheme.systemOverlayStyle,
      );
      await tester.drag(find.byType(ListView), const Offset(0, -900));
      await tester.pump(const Duration(milliseconds: 300));
      final SystemUiOverlayStyle after = currentStyle();
      expect(after, before);
      expect(
        after,
        Theme.of(
          tester.element(find.byType(AppGlassScaffold)),
        ).appBarTheme.systemOverlayStyle,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
