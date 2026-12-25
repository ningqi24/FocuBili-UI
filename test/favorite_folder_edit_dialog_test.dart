import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/features/profile/favorite_folder_edit_dialog.dart';
import 'package:focubili/services/app_behavior_preferences_service.dart';
import 'package:focubili/services/bilibili_auth_service.dart';
import 'package:focubili/services/bilibili_interaction_service.dart';
import 'package:focubili/services/cache_lifecycle.dart';
import 'support/app_test_harness.dart';

class _CookieStore implements BilibiliCookieStore {
  @override
  Future<String> readCookies() async => 'SESSDATA=s; bili_jct=csrf';
  @override
  Future<void> replaceCookies(String cookieHeader) async {}
  @override
  Future<void> clearBilibiliCookies() async {}
}

class _AuthApi implements BilibiliAuthApi {
  @override
  Future<BilibiliNavResponse> requestNavigation(String cookieHeader) async =>
      const BilibiliNavResponse(
        statusCode: 200,
        body: '{"code":0,"data":{"isLogin":true,"mid":42,"uname":"账号"}}',
      );
}

class _Prefs extends AppBehaviorPreferencesService {
  _Prefs({this.readOnly = false});
  final bool readOnly;
  @override
  Future<bool> loadAccountReadOnly() async => readOnly;
}

class _FakeRequest {
  _FakeRequest(this.responses);
  final Map<String, String> responses;
  final List<Uri> endpoints = <Uri>[];
  Future<BilibiliInteractionResponse> call(
    Uri endpoint, {
    required String cookieHeader,
    String? body,
  }) async {
    endpoints.add(endpoint);
    return BilibiliInteractionResponse(
      statusCode: 200,
      body: responses[endpoint.path] ?? '{"code":0,"data":{}}',
    );
  }
}

BilibiliInteractionService _service(
  _FakeRequest request, {
  bool readOnly = false,
}) => BilibiliInteractionService(
  authService: BilibiliAuthService(
    cookieStore: _CookieStore(),
    api: _AuthApi(),
  ),
  request: request.call,
  behaviorPreferencesService: _Prefs(readOnly: readOnly),
);

void main() {
  setUp(() {
    CacheLifecycle.accountScope = 'mid:42';
    CacheLifecycle.account.value = 1;
  });

  Widget host(BilibiliInteractionService service, {VoidCallback? onResult}) =>
      appTestApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                key: const Key('open-edit'),
                onPressed: () async {
                  await showFavoriteFolderEditDialog(
                    context,
                    service: service,
                    mediaId: 555,
                    ownerMid: 42,
                    isCurrent: () => true,
                  );
                  onResult?.call();
                },
                child: const Text('edit'),
              ),
            ),
          ),
        ),
      );

  Future<void> openDialog(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('open-edit')));
    await tester.pumpAndSettle();
  }

  testWidgets('加载后显示名称并允许改名保存', (tester) async {
    final request = _FakeRequest(<String, String>{
      '/x/v3/fav/folder/info':
          '{"code":0,"data":{"id":555,"mid":42,"title":"旧名","intro":"","cover":"","attr":3}}',
      '/x/v3/fav/folder/edit': '{"code":0,"data":{}}',
    });
    await tester.pumpWidget(host(_service(request)));
    await openDialog(tester);

    expect(find.text('编辑收藏夹'), findsOneWidget);
    final field = tester.widget<TextField>(
      find.byKey(const Key('favorite-folder-edit-title')),
    );
    expect(field.controller?.text, '旧名');

    await tester.enterText(
      find.byKey(const Key('favorite-folder-edit-title')),
      '新名',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('favorite-folder-edit-save')));
    await tester.pumpAndSettle();

    expect(
      request.endpoints.map((e) => e.path),
      contains('/x/v3/fav/folder/edit'),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('只读开启时显示错误且不提交', (tester) async {
    final request = _FakeRequest(<String, String>{});
    await tester.pumpWidget(host(_service(request, readOnly: true)));
    await openDialog(tester);
    expect(find.textContaining('账号只读'), findsOneWidget);
    expect(request.endpoints, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
