import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/models/course_cache_diagnostic.dart';
import 'package:focubili/services/bilibili_service.dart';
import 'package:focubili/services/offline_cache_locations.dart';

/// 验证离线缓存目录在非桌面平台的只读表现，以及诊断码的可解析性。
void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test('systemOnly instance exposes no active id on mobile', () async {
    final id = await OfflineCacheLocations.systemOnly.activeId();
    expect(id, isNull);
  });

  test('status is unavailable without a chosen root', () async {
    final status = await OfflineCacheLocations.systemOnly.status();
    expect(status.path, isNull);
  });

  test('reset is safe when nothing was chosen', () async {
    await OfflineCacheLocations.systemOnly.reset();
  });

  test('course cache diagnostic code round-trips', () {
    const diag = CourseCacheDiagnostic(
      CourseCacheStage.transport,
      CourseCacheReason.requestFailed,
    );
    final parsed = CourseCacheDiagnostic.fromCode(diag.code);
    expect(parsed?.stage, CourseCacheStage.transport);
    expect(parsed?.reason, CourseCacheReason.requestFailed);
  });

  test(
    'lookup exception carries transport status without exposing secrets',
    () {
      const error = BilibiliLookupException(
        '请求失败',
        httpStatus: 503,
        apiCode: -500,
      );
      expect(error.message, '请求失败');
      expect(error.httpStatus, 503);
      expect(error.apiCode, -500);
      expect(error.toString(), '请求失败');
    },
  );
}
