import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 「FocuBili」的手写笔顺数据与逐笔绘制。
///
/// 每个字母由若干子路径组成，按真实笔顺排列（先竖后横、字母间从左到右）。
/// 绘制时按路径长度推进，让线条像被写出来，而不是整块淡入。
abstract final class SplashHandwriting {
  /// 单个字母的字形高度；所有坐标都以这个高度为基准。
  static const double glyphHeight = 100;

  /// 每个字母的书写宽度，用于把字母依次排开。
  static const Map<String, double> _advance = <String, double>{
    'F': 64,
    'o': 60,
    'c': 54,
    'u': 60,
    'B': 58,
    'i': 16,
    'l': 20,
  };

  /// 每个字母的笔画：每笔是一串锚点，绘制时转成平滑曲线。
  static const Map<String, List<List<Offset>>>
  _glyphs = <String, List<List<Offset>>>{
    'F': <List<Offset>>[
      <Offset>[Offset(12, 100), Offset(11, 70), Offset(11, 30), Offset(13, 6)],
      <Offset>[Offset(13, 6), Offset(25, 5), Offset(45, 4), Offset(56, 3)],
      <Offset>[Offset(14, 50), Offset(26, 49), Offset(38, 48), Offset(48, 47)],
    ],
    'o': <List<Offset>>[
      <Offset>[
        Offset(28, 30),
        Offset(10, 30),
        Offset(4, 48),
        Offset(4, 62),
        Offset(4, 82),
        Offset(14, 96),
        Offset(28, 96),
        Offset(42, 96),
        Offset(52, 82),
        Offset(52, 62),
        Offset(52, 48),
        Offset(46, 30),
        Offset(28, 30),
      ],
    ],
    'c': <List<Offset>>[
      <Offset>[
        Offset(48, 34),
        Offset(38, 28),
        Offset(24, 30),
        Offset(16, 42),
        Offset(6, 56),
        Offset(6, 76),
        Offset(16, 88),
        Offset(24, 98),
        Offset(38, 98),
        Offset(48, 92),
      ],
    ],
    'u': <List<Offset>>[
      <Offset>[
        Offset(4, 32),
        Offset(4, 60),
        Offset(6, 82),
        Offset(16, 92),
        Offset(26, 100),
        Offset(40, 96),
        Offset(48, 84),
      ],
      <Offset>[Offset(48, 32), Offset(48, 60), Offset(48, 84), Offset(50, 96)],
    ],
    'B': <List<Offset>>[
      <Offset>[
        Offset(10, 100),
        Offset(9, 70),
        Offset(9, 30),
        Offset(10, 6),
        Offset(26, 4),
        Offset(44, 8),
        Offset(44, 26),
        Offset(44, 42),
        Offset(30, 50),
        Offset(14, 50),
        Offset(32, 50),
        Offset(50, 56),
        Offset(50, 74),
        Offset(50, 92),
        Offset(32, 98),
        Offset(12, 96),
      ],
    ],
    'i': <List<Offset>>[
      <Offset>[Offset(6, 34), Offset(6, 55), Offset(6, 78), Offset(6, 96)],
    ],
    'l': <List<Offset>>[
      Offset(8, 4),
      Offset(7, 40),
      Offset(6, 70),
      Offset(8, 96),
    ],
  };

  /// 单词「FocuBili」。
  static const String word = 'FocuBili';

  /// 按书写顺序返回整词的笔画；每个笔画已按字母位置平移。
  ///
  /// 返回值里每条路径是一串采样点，可以直接连成折线绘制。
  static List<List<Offset>> strokes() {
    final List<List<Offset>> result = <List<Offset>>[];
    double originX = 0;
    for (final String letter in word.split('')) {
      final List<List<Offset>>? glyph = _glyphs[letter];
      if (glyph == null) continue;
      for (final List<Offset> anchors in glyph) {
        result.add(_smooth(anchors, originX));
      }
      // 小写 i 的点：单独一笔，最后补上。
      if (letter == 'i') {
        result.add(<Offset>[Offset(6 + originX, 8), Offset(6 + originX, 9.5)]);
      }
      originX += _advance[letter] ?? 40;
    }
    return result;
  }

  /// 整词的书写宽度，用于居中。
  static double wordWidth() {
    double total = 0;
    for (final String letter in word.split('')) {
      total += _advance[letter] ?? 40;
    }
    return total;
  }

  /// 把锚点串转成平滑采样点：以相邻锚点为控制点做二次贝塞尔。
  static List<Offset> _smooth(List<Offset> anchors, double dx) {
    if (anchors.length < 2) {
      return <Offset>[for (final Offset a in anchors) a.translate(dx, 0)];
    }
    final List<Offset> points = <Offset>[anchors.first.translate(dx, 0)];
    for (int i = 1; i < anchors.length - 1; i++) {
      final Offset previous = anchors[i - 1];
      final Offset current = anchors[i];
      final Offset next = anchors[i + 1];
      // 二次贝塞尔：起点是上一段终点，控制点是当前锚点。
      for (int step = 1; step <= 6; step++) {
        final double t = step / 6;
        final double mt = 1 - t;
        final Offset point = Offset(
          mt * mt * previous.dx + 2 * mt * t * current.dx + t * t * next.dx,
          mt * mt * previous.dy + 2 * mt * t * current.dy + t * t * next.dy,
        );
        points.add(point.translate(dx, 0));
      }
    }
    points.add(anchors.last.translate(dx, 0));
    return points;
  }

  /// 所有笔画的累计长度，用于把进度映射到「写到哪一笔」。
  static List<double> strokeLengths(List<List<Offset>> strokes) {
    return <double>[for (final List<Offset> stroke in strokes) _length(stroke)];
  }

  /// 折线长度。
  static double _length(List<Offset> points) {
    double total = 0;
    for (int i = 0; i < points.length - 1; i++) {
      total += (points[i + 1] - points[i]).distance;
    }
    return total;
  }

  /// 返回从起点写到 [progress] 处应显示的折线集合。
  ///
  /// [progress] 为 0 时无内容，为 1 时返回全部笔画。
  static List<List<Offset>> partialStrokes(
    List<List<Offset>> strokes,
    List<double> lengths,
    double progress,
  ) {
    final double total = lengths.fold<double>(0, (a, b) => a + b);
    if (progress <= 0 || total <= 0) return const <List<Offset>>[];
    if (progress >= 1) return strokes;
    final double target = total * progress;
    final List<List<Offset>> visible = <List<Offset>>[];
    double consumed = 0;
    for (int i = 0; i < strokes.length; i++) {
      final List<Offset> stroke = strokes[i];
      final double length = lengths[i];
      if (consumed >= target) break;
      final double remain = target - consumed;
      if (remain >= length) {
        visible.add(stroke);
      } else if (remain > 0 && length > 0) {
        visible.add(_truncate(stroke, remain));
      }
      consumed += length;
    }
    return visible;
  }

  /// 截取折线的前 [limit] 长度。
  static List<Offset> _truncate(List<Offset> points, double limit) {
    final List<Offset> result = <Offset>[points.first];
    double run = 0;
    for (int i = 0; i < points.length - 1; i++) {
      final double segment = (points[i + 1] - points[i]).distance;
      if (run + segment >= limit) {
        final double ratio = segment == 0 ? 0 : (limit - run) / segment;
        result.add(Offset.lerp(points[i], points[i + 1], ratio)!);
        break;
      }
      result.add(points[i + 1]);
      run += segment;
    }
    return result;
  }

  /// 手写线条的绘制器：粗线、圆头圆角、带轻微笔锋。
  static CustomPainter painter({
    required double progress,
    required Color color,
    required double strokeWidth,
  }) {
    return SplashHandwritingPainter(
      progress: progress,
      color: color,
      strokeWidth: strokeWidth,
    );
  }
}

class SplashHandwritingPainter extends CustomPainter {
  SplashHandwritingPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  }) : _strokes = SplashHandwriting.strokes(),
       _lengths = SplashHandwriting.strokeLengths(SplashHandwriting.strokes());

  final double progress;
  final Color color;
  final double strokeWidth;
  final List<List<Offset>> _strokes;
  final List<double> _lengths;

  @override
  void paint(Canvas canvas, Size size) {
    final double wordWidth = SplashHandwriting.wordWidth();
    final double scale = size.width / wordWidth;
    final double dy = (size.height - SplashHandwriting.glyphHeight * scale) / 2;
    canvas.save();
    canvas.translate(0, dy);
    canvas.scale(scale);
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth / scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    for (final List<Offset> stroke in SplashHandwriting.partialStrokes(
      _strokes,
      _lengths,
      progress,
    )) {
      if (stroke.length < 2) {
        // 单点笔画（i 的点）画成小圆。
        canvas.drawCircle(
          stroke.first,
          paint.strokeWidth / 2,
          paint..style = PaintingStyle.fill,
        );
        paint.style = PaintingStyle.stroke;
        continue;
      }
      final Path path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (int i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      canvas.drawPath(path, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(SplashHandwritingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
