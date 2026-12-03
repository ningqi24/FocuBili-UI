import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focubili/models/video_note.dart';
import 'package:focubili/services/video_note_service.dart';

/// 验证 1.9.0 多画面笔记：旧单图迁移、多帧往返、帧顺序与文件清理。
void main() {
  late Directory temp;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    temp = await Directory.systemTemp.createTemp('note_frames_test');
  });

  tearDown(() async {
    if (temp.existsSync()) await temp.delete(recursive: true);
  });

  Future<String> makeFile(String name) async {
    final file = File('${temp.path}/$name')..writeAsStringSync('img');
    return file.path;
  }

  VideoNote note({List<VideoNoteFrame> frames = const [], String? framePath}) =>
      VideoNote(
        id: 'n1',
        bvid: 'BV1GJ411x7h7',
        videoTitle: '视频',
        ownerName: 'UP',
        partCid: 1,
        partPageNumber: 1,
        partTitle: 'P1',
        title: '标题',
        body: '正文',
        createdAt: DateTime(2026, 7, 15, 19),
        updatedAt: DateTime(2026, 7, 15, 19),
        position: const Duration(seconds: 12),
        framePath: framePath,
        frames: frames,
      );

  Future<VideoNoteService> service() async {
    final prefs = await SharedPreferences.getInstance();
    return VideoNoteService(preferencesLoader: () async => prefs);
  }

  test('旧单图记录迁移为单帧，framePath 仍返回第一张', () async {
    final path = await makeFile('legacy.png');
    final parsed = VideoNote.tryParse(note(framePath: path).toJson());
    expect(parsed, isNotNull);
    expect(parsed!.allFrames, hasLength(1));
    expect(parsed.allFrames.single.path, path);
    expect(parsed.framePath, path);
  });

  test('多画面按顺序往返序列化', () async {
    final a = await makeFile('a.png');
    final b = await makeFile('b.png');
    final original = note(
      frames: <VideoNoteFrame>[
        VideoNoteFrame(path: a, position: const Duration(seconds: 5)),
        VideoNoteFrame(path: b, position: const Duration(seconds: 9)),
      ],
    );
    final parsed = VideoNote.tryParse(original.toJson());
    expect(parsed!.frames.map((f) => f.path).toList(), <String>[a, b]);
    expect(parsed.frames.map((f) => f.position.inSeconds).toList(), <int>[
      5,
      9,
    ]);
  });

  test('保存后移除某帧会删除对应的旧文件', () async {
    final a = await makeFile('a.png');
    final b = await makeFile('b.png');
    final svc = await service();
    await svc.saveNote(
      note(
        frames: <VideoNoteFrame>[
          VideoNoteFrame(path: a, position: const Duration(seconds: 5)),
          VideoNoteFrame(path: b, position: const Duration(seconds: 9)),
        ],
      ),
    );
    expect(File(a).existsSync(), isTrue);

    await svc.saveNote(
      note(
        frames: <VideoNoteFrame>[
          VideoNoteFrame(path: b, position: const Duration(seconds: 9)),
        ],
      ),
    );
    expect(File(a).existsSync(), isFalse);
    expect(File(b).existsSync(), isTrue);
  });

  test('删除笔记时清理全部画面文件', () async {
    final a = await makeFile('a.png');
    final b = await makeFile('b.png');
    final svc = await service();
    await svc.saveNote(
      note(
        frames: <VideoNoteFrame>[
          VideoNoteFrame(path: a, position: const Duration(seconds: 5)),
          VideoNoteFrame(path: b, position: const Duration(seconds: 9)),
        ],
      ),
    );
    await svc.deleteNote('n1');
    expect(File(a).existsSync(), isFalse);
    expect(File(b).existsSync(), isFalse);
  });

  test('非法帧条目被忽略，不影响合法帧', () {
    final note = VideoNote.tryParse(<String, Object?>{
      'id': 'n2',
      'bvid': 'BV1GJ411x7h7',
      'videoTitle': '视频',
      'ownerName': 'UP',
      'partCid': 1,
      'partPageNumber': 1,
      'partTitle': 'P1',
      'title': '标题',
      'body': '正文',
      'createdAt': '2026-07-15T19:00:00.000',
      'updatedAt': '2026-07-15T19:00:00.000',
      'positionMs': 12000,
      'frames': <Object?>[
        <String, Object?>{'path': '/ok.png', 'positionMs': 1000},
        <String, Object?>{'path': '', 'positionMs': 2000},
        'not-a-map',
      ],
    });
    expect(note, isNotNull);
    expect(note!.frames, hasLength(1));
    expect(note.frames.single.path, '/ok.png');
  });
}
