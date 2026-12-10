import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/services/app_update_downloader.dart';

void main() {
  /// 本项目 Release 的下载地址是本服务唯一接受的来源。
  test('只接受本项目 Release 的下载地址', () {
    expect(
      AppUpdateDownloader.isTrustedUpdateUri(
        Uri.parse(
          'https://github.com/ningqi24/FocuBili-UI/releases/download/v1.9.1/'
          'FocuBili-v1.9.1-android.apk',
        ),
      ),
      isTrue,
    );
  });

  test('拒绝其他仓库、其他主机与明文地址', () {
    final List<String> rejected = <String>[
      // 别的仓库：更新包来源必须固定，不能接受任意 GitHub Release。
      'https://github.com/other/FocuBili/releases/download/v1.9.1/app.apk',
      // 别的域名：即使是 GitHub 之外的合法 CDN 也不接受。
      'https://example.com/ningqi24/focubili-ui/releases/download/v1/app.apk',
      // 明文：更新包可执行，不允许降级到 HTTP。
      'http://github.com/ningqi24/focubili-ui/releases/download/v1/app.apk',
      // 非 Release 路径。
      'https://github.com/ningqi24/FocuBili-UI/raw/master/app.apk',
    ];
    for (final String value in rejected) {
      expect(
        AppUpdateDownloader.isTrustedUpdateUri(Uri.parse(value)),
        isFalse,
        reason: value,
      );
    }
  });

  test('不可信地址在发起任何网络请求前就被拒绝', () async {
    final Directory directory = await Directory.systemTemp.createTemp(
      'focubili-update-test',
    );
    addTearDown(() => directory.delete(recursive: true));
    const AppUpdateDownloader downloader = AppUpdateDownloader();
    await expectLater(
      downloader.download(
        Uri.parse('https://example.com/app.apk'),
        fileName: 'app.apk',
        directory: () async => directory,
      ),
      throwsA(isA<AppUpdateDownloadException>()),
    );
    // 被拒绝时不应留下任何文件。
    expect(directory.listSync(), isEmpty);
  });
}
