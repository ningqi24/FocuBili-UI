import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/platform/app_platform.dart';
import 'package:focubili/services/local_export_service.dart';

/// 验证本机导出服务的取消、桌面校验与安全错误码（不触碰真实文件系统与系统保存框）。
void main() {
  const bytes = <int>[1, 2, 3];

  test('用户取消保存返回 null', () async {
    final service = LocalExportService(
      platform: AppPlatform.android,
      saveDialog: (request) async => null,
    );
    expect(
      await service.save(fileName: 'a.png', bytes: Uint8List.fromList(bytes)),
      isNull,
    );
  });

  test('移动端写入成功返回路径，不做桌面校验', () async {
    var verified = false;
    final service = LocalExportService(
      platform: AppPlatform.android,
      saveDialog: (request) async => '/sdcard/a.png',
      verifyFile: (path, len) async => verified = true,
    );
    final path = await service.save(
      fileName: 'a.png',
      bytes: Uint8List.fromList(bytes),
    );
    expect(path, '/sdcard/a.png');
    expect(verified, isFalse);
  });

  test('桌面端保存后校验文件', () async {
    String? verifiedPath;
    final service = LocalExportService(
      platform: AppPlatform.windows,
      saveDialog: (request) async => r'C:\tmp\a.png',
      verifyFile: (path, len) async => verifiedPath = path,
    );
    final path = await service.save(
      fileName: 'a.png',
      bytes: Uint8List.fromList(bytes),
    );
    expect(path, r'C:\tmp\a.png');
    expect(verifiedPath, r'C:\tmp\a.png');
  });

  test('保存失败抛出只含平台与安全错误码的异常', () async {
    final service = LocalExportService(
      platform: AppPlatform.windows,
      saveDialog: (request) async => throw StateError('boom secret path'),
    );
    await expectLater(
      service.save(fileName: 'a.png', bytes: Uint8List.fromList(bytes)),
      throwsA(
        isA<LocalExportException>()
            .having((e) => e.platform, 'platform', AppPlatform.windows)
            .having((e) => e.code, 'code', 'unexpected_error'),
      ),
    );
  });

  test('扩展名取自文件名', () {
    const request = LocalExportRequest(
      fileName: 'shot.WEBP',
      bytes: Uint8List(0),
    );
    expect(request.extension, 'webp');
  });
}
