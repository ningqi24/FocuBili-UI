import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/services/settings_transfer_service.dart';

/// 验证设置/登录文本迁移的 UTF-8 上限判定（不依赖界面）。
void main() {
  test('fitsTransferLimit 接受小文本、拒绝超过 2MB', () {
    expect(SettingsTransferService.fitsTransferLimit('{}'), isTrue);
    // 纯 ASCII：2MB 以内接受
    expect(
      SettingsTransferService.fitsTransferLimit('a' * (2 * 1024 * 1024)),
      isTrue,
    );
    // 超过 2MB 拒绝
    expect(
      SettingsTransferService.fitsTransferLimit('a' * (2 * 1024 * 1024 + 1)),
      isFalse,
    );
  });

  test('多字节字符按 UTF-8 字节数判定', () {
    // 中文 3 字节/字；长度 > maximumBytes/3 时会真正编码校验
    final tooMany = '中' * (1024 * 1024); // 约 3MB UTF-8
    expect(SettingsTransferService.fitsTransferLimit(tooMany), isFalse);
  });
}
