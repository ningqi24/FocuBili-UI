import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/core/ui/ui.dart';
import 'support/app_test_harness.dart';

void main() {
  group('AppCard', () {
    testWidgets('三档层级都能渲染且带圆角', (WidgetTester tester) async {
      for (final AppCardVariant variant in AppCardVariant.values) {
        await tester.pumpWidget(
          appTestApp(
            home: Scaffold(
              body: AppCard(variant: variant, child: const Text('内容')),
            ),
          ),
        );
        expect(find.text('内容'), findsOneWidget);
        expect(tester.widget<AppCard>(find.byType(AppCard)).variant, variant);
        if (variant == AppCardVariant.glass) {
          expect(find.byType(AppGlass), findsOneWidget);
          expect(find.byType(BackdropFilter), findsOneWidget);
          expect(tester.takeException(), isNull);
          continue;
        }
        final DecoratedBox box = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byType(AppCard),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        final BoxDecoration decoration = box.decoration as BoxDecoration;
        expect(
          decoration.borderRadius,
          BorderRadius.circular(AppRadiusRaw.card),
        );
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('无 onTap 时不出现水波纹层', (WidgetTester tester) async {
      await tester.pumpWidget(
        appTestApp(
          home: Scaffold(body: AppCard(child: Text('静态'))),
        ),
      );
      expect(find.byType(InkWell), findsNothing);
    });

    testWidgets('默认档使用发丝描边且不投影', (WidgetTester tester) async {
      await tester.pumpWidget(
        appTestApp(
          home: const Scaffold(body: AppCard(child: Text('默认'))),
        ),
      );
      final DecoratedBox box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(AppCard),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final BoxDecoration decoration = box.decoration as BoxDecoration;
      expect(decoration.boxShadow, isEmpty);
      expect(decoration.border, isNotNull);
    });

    testWidgets('raised 保留双层阴影，glass 使用玻璃层', (WidgetTester tester) async {
      await tester.pumpWidget(
        appTestApp(
          home: const Scaffold(
            body: AppCard(variant: AppCardVariant.raised, child: Text('抬升')),
          ),
        ),
      );
      final DecoratedBox raised = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(AppCard),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect((raised.decoration as BoxDecoration).boxShadow, hasLength(2));
      await tester.pumpWidget(
        appTestApp(
          home: const Scaffold(
            body: AppCard(variant: AppCardVariant.glass, child: Text('玻璃')),
          ),
        ),
      );
      expect(find.byType(AppGlass), findsOneWidget);
      expect(find.byType(BackdropFilter), findsOneWidget);
    });

    testWidgets('有 onTap 时可点击并回调', (WidgetTester tester) async {
      int taps = 0;
      await tester.pumpWidget(
        appTestApp(
          home: Scaffold(
            body: AppCard(onTap: () => taps++, child: const Text('可点')),
          ),
        ),
      );
      expect(find.byType(InkWell), findsOneWidget);
      await tester.tap(find.text('可点'));
      await tester.pumpAndSettle();
      expect(taps, 1);
    });
  });

  group('AppSkeleton', () {
    testWidgets('默认播放扫光动画', (WidgetTester tester) async {
      await tester.pumpWidget(
        appTestApp(home: const Scaffold(body: AppSkeleton(height: 20))),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(ShaderMask), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('系统减弱动态时退化成静态块', (WidgetTester tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: appTestApp(
            home: const Scaffold(body: AppSkeleton(height: 20)),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      // 降级时不使用 ShaderMask，避免持续重绘。
      expect(find.byType(ShaderMask), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('AppButton', () {
    testWidgets('禁用态不响应点击', (WidgetTester tester) async {
      await tester.pumpWidget(
        appTestApp(
          home: Scaffold(body: AppButton(label: '保存')),
        ),
      );
      final FilledButton button = tester.widget<FilledButton>(
        find.byType(FilledButton),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('四种语义各自映射到对应 Material 按钮', (WidgetTester tester) async {
      const Map<AppButtonVariant, Type> expected = <AppButtonVariant, Type>{
        AppButtonVariant.filled: FilledButton,
        AppButtonVariant.tonal: FilledButton,
        AppButtonVariant.outlined: OutlinedButton,
        AppButtonVariant.text: TextButton,
      };
      for (final MapEntry<AppButtonVariant, Type> entry in expected.entries) {
        await tester.pumpWidget(
          appTestApp(
            home: Scaffold(
              body: AppButton(
                label: '按钮',
                variant: entry.key,
                onPressed: () {},
              ),
            ),
          ),
        );
        expect(find.byType(entry.value), findsWidgets);
      }
    });
  });

  group('AppEmptyState', () {
    testWidgets('同时给出文案与回调才显示按钮', (WidgetTester tester) async {
      await tester.pumpWidget(
        appTestApp(
          home: Scaffold(
            body: AppEmptyState(icon: Icons.inbox_outlined, title: '暂无内容'),
          ),
        ),
      );
      expect(find.text('暂无内容'), findsOneWidget);
      expect(find.byType(AppButton), findsNothing);
    });

    testWidgets('完整配置时显示图标、说明与操作', (WidgetTester tester) async {
      await tester.pumpWidget(
        appTestApp(
          home: Scaffold(
            body: AppEmptyState(
              icon: Icons.inbox_outlined,
              title: '暂无收藏',
              description: '去搜索页找点喜欢的视频',
              actionLabel: '去搜索',
              onAction: () {},
            ),
          ),
        ),
      );
      expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
      expect(find.text('去搜索页找点喜欢的视频'), findsOneWidget);
      expect(find.byType(AppButton), findsOneWidget);
    });
  });

  group('令牌', () {
    test('间距、圆角、时长保持单调递增', () {
      expect(AppSpacing.xxs, lessThan(AppSpacing.xs));
      expect(AppSpacing.xs, lessThan(AppSpacing.sm));
      expect(AppSpacing.sm, lessThan(AppSpacing.md));
      expect(AppSpacing.md, lessThan(AppSpacing.lg));
      expect(AppSpacing.lg, lessThan(AppSpacing.xl));
      expect(AppSpacing.xl, lessThan(AppSpacing.xxl));

      expect(AppRadius.xs, lessThan(AppRadius.sm));
      expect(AppRadius.sm, lessThan(AppRadius.md));
      expect(AppRadius.md, lessThan(AppRadius.card));
      expect(AppRadius.card, lessThan(AppRadius.panel));

      expect(AppDuration.fast, lessThan(AppDuration.normal));
      expect(AppDuration.normal, lessThan(AppDuration.slow));
    });

    test('层级阴影按视觉重量递增', () {
      expect(AppElevation.flat(Brightness.light), isEmpty);
      expect(
        AppElevation.raised(Brightness.light).length,
        lessThan(AppElevation.floating(Brightness.light).length),
      );
    });
  });
}
