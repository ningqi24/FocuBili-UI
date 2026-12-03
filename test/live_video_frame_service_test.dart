import 'package:flutter_test/flutter_test.dart';

import 'package:focubili/services/live_video_frame_playback_service.dart';

/// 验证实时截帧位置只在稳定窗口内被接受。
void main() {
  test('returns midpoint inside a short monotonic window', () {
    final before = const Duration(seconds: 10);
    final after = const Duration(seconds: 10, milliseconds: 200);
    expect(
      liveVideoFramePosition(before, after),
      const Duration(seconds: 10, milliseconds: 100),
    );
  });

  test('accepts zero-length window at the same position', () {
    const at = Duration(seconds: 5);
    expect(liveVideoFramePosition(at, at), at);
  });

  test('rejects a window longer than 350ms', () {
    const before = Duration(seconds: 1);
    final after = const Duration(seconds: 1, milliseconds: 400);
    expect(liveVideoFramePosition(before, after), isNull);
  });

  test('rejects negative or backwards timestamps', () {
    expect(
      liveVideoFramePosition(const Duration(milliseconds: -1), Duration.zero),
      isNull,
    );
    expect(
      liveVideoFramePosition(
        const Duration(seconds: 3),
        const Duration(seconds: 2),
      ),
      isNull,
    );
  });

  test('LiveVideoFrame carries path, position and identity', () {
    const frame = LiveVideoFrame(
      path: '/tmp/frame.png',
      position: Duration(seconds: 42),
      bvid: 'BV1xx411c7mD',
      cid: 123,
    );
    expect(frame.path, '/tmp/frame.png');
    expect(frame.position, const Duration(seconds: 42));
    expect(frame.bvid, 'BV1xx411c7mD');
    expect(frame.cid, 123);
  });
}
