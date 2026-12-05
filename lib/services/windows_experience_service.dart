import 'dart:ui' as ui;
import 'package:flutter/services.dart';

// 播放器各扩展通过本库导入共享的全屏协调器。
export 'windows_fullscreen_coordinator.dart' show WindowsFullscreenCoordinator;

/// Wraps runner-owned Windows operations with a testable typed method channel.
class WindowsExperienceService {
  /// Uses the shared runner channel unless a test supplies an isolated channel.
  const WindowsExperienceService({
    this.channel = const MethodChannel('com.focubili.app/windows_experience'),
  });
  final MethodChannel channel;

  /// 通知 Runner：window_manager 已绑定 HWND。
  Future<void> markWindowManagerReady() async {
    await channel.invokeMethod<bool>('markWindowManagerReady');
  }

  /// Copies actual image pixels in both PNG and widely supported Windows DIB formats.
  Future<void> copyImage({
    required Uint8List png,
    required Uint8List rgba,
    required int width,
    required int height,
  }) => channel.invokeMethod<void>('copyImage', {
    'png': png,
    'rgba': rgba,
    'width': width,
    'height': height,
  });

  /// Converts a rendered image to the same PNG/DIB clipboard contract for every share entry.
  Future<void> copyRenderedImage(
    ui.Image image, {
    required Uint8List png,
  }) async {
    final raw = await image.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    if (raw == null) throw StateError('无法读取图片像素。');
    await copyImage(
      png: png,
      rgba: raw.buffer.asUint8List(raw.offsetInBytes, raw.lengthInBytes),
      width: image.width,
      height: image.height,
    );
  }

  /// Marks fullscreen and skips bottom taskbar trigger pixels while retaining monitor exits.
  Future<void> setFullscreenProtection(bool enabled) async {
    await channel.invokeMethod<bool>('setFullscreenProtection', {
      'enabled': enabled,
    });
  }

  /// 查询 Runner 窗口当前是否处于原生全屏。
  Future<bool> isWindowFullscreen() async {
    final bool? result = await channel.invokeMethod<bool>('isWindowFullscreen');
    return result == true;
  }

  /// 请求切换原生全屏，并返回 Runner 是否确认成功。
  /// 未注册原生实现时返回 null，视为没有可操作的原生窗口（组件测试/旧版 Runner）。
  Future<bool> setWindowFullscreen(bool enabled) async {
    final bool? result = await channel.invokeMethod<bool>(
      'setWindowFullscreen',
      <String, Object?>{'enabled': enabled},
    );
    return result ?? true;
  }
}
