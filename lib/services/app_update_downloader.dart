import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'app_update_service.dart';
import 'download_control.dart';
import 'resumable_media_download.dart';

/// 应用更新包下载：把 Release 里的安装包取到本机，供用户手动安装。
///
/// 只负责下载与落盘，不尝试自动安装——安装动作需要平台权限与用户确认，
/// 由界面层另行引导。断点续传、重定向跟随和校验沿用
/// [ResumableMediaDownload] 的既有实现。
class AppUpdateDownloader {
  /// 允许测试注入下载实现与目录解析，生产环境使用真实文件系统。
  const AppUpdateDownloader({
    ResumableMediaDownload? download,
    Future<Directory> Function()? directory,
  }) : _download = download,
       _directory = directory;

  final ResumableMediaDownload? _download;
  final Future<Directory> Function()? _directory;

  /// 更新包只从本项目 Release 的下载地址获取。
  ///
  /// 与媒体下载不同，这里不接受任意 CDN：更新包可执行，来源必须固定。
  static bool isTrustedUpdateUri(Uri uri) {
    return uri.scheme.toLowerCase() == 'https' &&
        uri.host.toLowerCase() == 'github.com' &&
        uri.userInfo.isEmpty &&
        (!uri.hasPort || uri.port == 443) &&
        uri.fragment.isEmpty &&
        uri.path.toLowerCase().startsWith(
          '/ningqi24/focubili-ui/releases/download/',
        );
  }

  /// 下载更新包并返回落盘文件；调用方负责在完成后引导用户安装。
  Future<File> download(
    Uri uri, {
    required String fileName,
    void Function(int received, int? total)? onProgress,
    DownloadControl? control,
    Future<Directory> Function()? directory,
  }) async {
    if (!isTrustedUpdateUri(uri)) {
      throw const AppUpdateDownloadException('更新包地址不在可信范围内。');
    }
    final Directory targetDirectory =
        await (directory ?? _directory ?? _defaultDirectory)();
    if (!await targetDirectory.exists()) {
      await targetDirectory.create(recursive: true);
    }
    final File target = File(
      targetDirectory.path + Platform.pathSeparator + fileName,
    );
    final ResumableMediaDownload engine =
        _download ?? ResumableMediaDownload(acceptUri: isTrustedUpdateUri);
    try {
      await engine.download(
        uri,
        const <String, String>{'Accept': 'application/octet-stream'},
        target,
        onProgress ?? (int _, int? __) {},
        control: control,
        mediaIdentity: fileName,
      );
    } on DownloadInterrupted {
      rethrow;
    } catch (error) {
      throw AppUpdateDownloadException('下载更新包失败，请稍后重试。');
    }
    if (!await target.exists() || await target.length() == 0) {
      throw const AppUpdateDownloadException('更新包下载不完整，请重试。');
    }
    return target;
  }

  /// 更新包放在应用支持目录，随应用数据一起管理。
  Future<Directory> _defaultDirectory() async {
    final Directory base = await getApplicationSupportDirectory();
    return Directory(base.path + Platform.pathSeparator + 'updates');
  }
}

/// 更新包下载失败；message 面向用户，不包含服务端原文。
class AppUpdateDownloadException implements Exception {
  /// 保存可直接展示给用户的原因。
  const AppUpdateDownloadException(this.message);

  final String message;

  @override
  String toString() => message;
}
