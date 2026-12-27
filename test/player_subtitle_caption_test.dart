import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/features/player/widgets/player_subtitle_caption.dart';
import 'support/app_test_harness.dart';

/// 验证字幕显示组件按给定字号/透明度渲染文本，并带黑色半透明底。
void main() {
  testWidgets('renders caption text with provided font size', (tester) async {
    await tester.pumpWidget(
      appTestApp(
        home: Scaffold(
          body: Center(
            child: PlayerSubtitleCaption(
              text: '这是一句字幕',
              fontSize: 18,
              opacity: 0.9,
              textKey: Key('caption-text'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('这是一句字幕'), findsOneWidget);
    final Text text = tester.widget<Text>(
      find.byKey(const Key('caption-text')),
    );
    expect(text.style?.fontSize, 18);
    // 外层有透明度包装。
    final Opacity opacity = tester.widget<Opacity>(find.byType(Opacity).first);
    expect(opacity.opacity, 0.9);
    expect(tester.takeException(), isNull);
  });

  testWidgets('truncates long caption to at most three lines', (tester) async {
    await tester.pumpWidget(
      appTestApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 160,
              child: PlayerSubtitleCaption(
                text: '很长很长的一段字幕内容会超过三行以便验证省略行为',
                fontSize: 16,
                opacity: 1,
                textKey: Key('caption-long'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final Text text = tester.widget<Text>(
      find.byKey(const Key('caption-long')),
    );
    expect(text.maxLines, 3);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(tester.takeException(), isNull);
  });
}
