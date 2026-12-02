import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/features/player/player_page.dart';
import 'package:focubili/models/video_preview.dart';
import 'package:focubili/services/video_tag_preferences.dart';

/// 验证视频标签显示偏好的持久化与默认值（不依赖界面）。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test('默认开启“点击后展开”，可保存并读回', () async {
    expect(await VideoTagPreferences.load(), VideoTagMode.onTap);
    expect(await VideoTagPreferences.save(VideoTagMode.expanded), isTrue);
    expect(await VideoTagPreferences.load(), VideoTagMode.expanded);
    expect(await VideoTagPreferences.save(VideoTagMode.hidden), isTrue);
    expect(await VideoTagPreferences.load(), VideoTagMode.hidden);
  });

  test('损坏的存值回退默认', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      VideoTagPreferences.key: 'not-a-mode',
    });
    expect(await VideoTagPreferences.load(), VideoTagMode.onTap);
  });
}
