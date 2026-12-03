import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/services/app_update_release_manifest.dart';

/// 验证 Beta 发布清单的严格解析：版本/构建号/资产/校验和必须自洽。
void main() {
  const tag = 'v1.9.0-beta.2';
  const sha = '0123456789abcdef0123456789abcdef01234567';
  const cert =
      '0123456789abcdef0123456789abcdef'
      '0123456789abcdef0123456789abcdef';
  const apk = 'FocuBili-v1.9.0-beta.2-android-preview.apk';

  Map<String, Object?> valid() => <String, Object?>{
    'format': 'focubili.beta-release',
    'version': 1,
    'channel': 'beta',
    'tag': tag,
    'sourceSha': sha,
    'releaseVersion': '1.9.0-beta.2',
    'baseVersion': '1.9.0',
    'betaNumber': 2,
    'buildNumber': 2042,
    'android': <String, Object?>{
      'package': 'com.focubili.app.preview',
      'versionName': '1.9.0-beta.2',
      'versionCode': 2042,
      'file': apk,
      'bytes': 1024,
      'sha256': cert,
      'certificateSha256': cert,
    },
    'assets': <Object?>[
      <String, Object?>{
        'platform': 'android',
        'file': apk,
        'bytes': 1024,
        'sha256': cert,
      },
      <String, Object?>{
        'platform': 'windows',
        'file': 'FocuBili-v1.9.0-beta.2-windows-x64.zip',
        'bytes': 2048,
        'sha256': cert,
      },
    ],
  };

  test('合法清单解析成功', () {
    final manifest = AppUpdateReleaseManifest.tryParse(valid(), tag);
    expect(manifest, isNotNull);
    expect(manifest!.sourceSha, sha);
    expect(manifest.assets, hasLength(2));
    expect(manifest.android['versionCode'], 2042);
  });

  test('tag 不匹配或格式错误时拒绝', () {
    expect(AppUpdateReleaseManifest.tryParse(valid(), 'v1.9.0-beta.3'), isNull);
    final wrongFormat = valid()..['format'] = 'other';
    expect(AppUpdateReleaseManifest.tryParse(wrongFormat, tag), isNull);
    final wrongChannel = valid()..['channel'] = 'stable';
    expect(AppUpdateReleaseManifest.tryParse(wrongChannel, tag), isNull);
  });

  test('构建号与 beta 号不自洽时拒绝', () {
    final badBeta = valid()..['betaNumber'] = 3;
    expect(AppUpdateReleaseManifest.tryParse(badBeta, tag), isNull);
    final badBuild = valid()..['buildNumber'] = 0;
    expect(AppUpdateReleaseManifest.tryParse(badBuild, tag), isNull);
    final badBase = valid()..['baseVersion'] = '1.8.0';
    expect(AppUpdateReleaseManifest.tryParse(badBase, tag), isNull);
  });

  test('android 段与 assets 不一致时拒绝', () {
    final mismatch = valid();
    (mismatch['android'] as Map<String, Object?>)['bytes'] = 999;
    expect(AppUpdateReleaseManifest.tryParse(mismatch, tag), isNull);

    final duplicated = valid();
    (duplicated['assets'] as List<Object?>).add(<String, Object?>{
      'platform': 'android',
      'file': apk,
      'bytes': 1024,
      'sha256': cert,
    });
    expect(AppUpdateReleaseManifest.tryParse(duplicated, tag), isNull);
  });

  test('非法哈希长度、文件名或平台时拒绝', () {
    final shortHash = valid();
    (shortHash['android'] as Map<String, Object?>)['sha256'] = 'abc';
    expect(AppUpdateReleaseManifest.tryParse(shortHash, tag), isNull);

    final badName = valid();
    (badName['assets'] as List<Object?>)[1] = <String, Object?>{
      'platform': 'windows',
      'file': '../evil.exe',
      'bytes': 2048,
      'sha256': cert,
    };
    expect(AppUpdateReleaseManifest.tryParse(badName, tag), isNull);

    final badPlatform = valid();
    (badPlatform['assets'] as List<Object?>)[1] = <String, Object?>{
      'platform': 'solaris',
      'file': 'FocuBili-v1.9.0-beta.2-other.bin',
      'bytes': 2048,
      'sha256': cert,
    };
    expect(AppUpdateReleaseManifest.tryParse(badPlatform, tag), isNull);
  });

  test('缺少 android 资产时拒绝', () {
    final noAndroid = valid();
    noAndroid['assets'] = <Object?>[
      <String, Object?>{
        'platform': 'windows',
        'file': 'FocuBili-v1.9.0-beta.2-windows-x64.zip',
        'bytes': 2048,
        'sha256': cert,
      },
    ];
    expect(AppUpdateReleaseManifest.tryParse(noAndroid, tag), isNull);
  });
}
