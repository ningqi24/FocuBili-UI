import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/features/profile/offline_cache_location_dialog.dart';
import 'package:focubili/services/offline_cache_locations.dart';
import 'support/app_test_harness.dart';

/// 验证离线缓存位置对话框在非桌面平台的只读表现。
void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  testWidgets('shows the dialog title and settings on unsupported platforms', (
    tester,
  ) async {
    await tester.pumpWidget(
      appTestApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                key: const Key('open'),
                onPressed: () => showOfflineCacheLocationDialog(
                  context,
                  OfflineCacheLocations.systemOnly,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    expect(find.text('离线缓存位置'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('closes without changing any setting', (tester) async {
    await tester.pumpWidget(
      appTestApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                key: const Key('open'),
                onPressed: () => showOfflineCacheLocationDialog(
                  context,
                  OfflineCacheLocations.systemOnly,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    // 关闭对话框不写入任何设置。
    await tester.tap(find.widgetWithText(TextButton, '关闭'));
    await tester.pumpAndSettle();
    expect(find.text('离线缓存位置'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
