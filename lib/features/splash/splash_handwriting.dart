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
      <Offset>[Offset(8, 4), Offset(7, 40), Offset(6, 70), Offset(8, 96)],
    ],
  };

  /// 单词「FocuBili」。
  static const String word = 'FocuBili';

  /// 预计算的全部笔画；只在首次使用时构建一次，避免每帧重算。
  static final List<Stroke> _strokes = _build();

  /// 整词的书写宽度，用于居中与等比缩放。
  static final double wordWidth = _computeWordWidth();

  /// 已缓存的笔画数据（只读）。
  static List<Stroke> get strokes => _strokes;

  /// 按书写顺序构建整词笔画；每个笔画带累计长度，供逐帧截取。
  static List<Stroke> _build() {
    final List<Stroke> result = <Stroke>[];
    double originX = 0;
    for (final String letter in word.split('')) {
      final List<List<Offset>>? glyph = _glyphs[letter];
      if (glyph == null) continue;
      for (final List<Offset> anchors in glyph) {
        result.add(Stroke.of(_smooth(anchors, originX)));
      }
      // 小写 i 的点：单独一笔，最后补上。
      if (letter == 'i') {
        result.add(
          Stroke.of(<Offset>[Offset(6 + originX, 8), Offset(6 + originX, 9.5)]),
        );
      }
      originX += _advance[letter] ?? 40;
    }
    return List<Stroke>.unmodifiable(result);
  }

  static double _computeWordWidth() {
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
      for (int step = 1; step <= 8; step++) {
        final double t = step / 8;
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

  /// 手写线条的绘制器：粗线、圆头、带笔锋收放。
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

/// 一条已预处理的笔画：采样点与累计弧长。
class Stroke {
  Stroke._(this.points, this.cumulative, this.length);

  /// 由采样点构建，并算出每个点对应的累计弧长。
  factory Stroke.of(List<Offset> points) {
    if (points.length < 2) {
      return Stroke._(points, const <double>[0], 0);
    }
    final List<double> cumulative = <double>[0];
    double run = 0;
    for (int i = 0; i < points.length - 1; i++) {
      run += (points[i + 1] - points[i]).distance;
      cumulative.add(run);
    }
    return Stroke._(points, cumulative, run);
  }

  final List<Offset> points;
  final List<double> cumulative;
  final double length;

  /// 截取前 [limit] 弧长的点列；[limit] 不小于总长时返回全部。
  List<Offset> take(double limit) {
    if (limit >= length) return points;
    if (limit <= 0) return const <Offset>[];
    final List<Offset> result = <Offset>[points.first];
    for (int i = 1; i < points.length; i++) {
      if (cumulative[i] >= limit) {
        final double span = cumulative[i] - cumulative[i - 1];
        final double ratio = span <= 0 ? 0 : (limit - cumulative[i - 1]) / span;
        result.add(Offset.lerp(points[i - 1], points[i], ratio)!);
        break;
      }
      result.add(points[i]);
    }
    return result;
  }
}

class SplashHandwritingPainter extends CustomPainter {
  SplashHandwritingPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final double strokeWidth;

  /// 笔锋宽度曲线：起笔略细、行笔中段最粗、收笔收窄，模拟毛笔提按。
  static double _brushScale(double t) {
    // t 为笔画内的相对位置 0..1。
    // 起笔更细、行笔更饱满、收笔更尖，让笔锋看得出来。
    const double start = 0.28;
    const double peak = 1.0;
    const double end = 0.34;
    if (t < 0.22) {
      return start + (peak - start) * (t / 0.22);
    }
    if (t < 0.58) return peak;
    return peak - (peak - end) * ((t - 0.58) / 0.42);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final List<Stroke> strokes = SplashHandwriting.strokes;
    final double wordWidth = SplashHandwriting.wordWidth;
    final double scale = size.width / wordWidth;
    final double dy = (size.height - SplashHandwriting.glyphHeight * scale) / 2;

    double total = 0;
    for (final Stroke stroke in strokes) {
      total += stroke.length;
    }
    double target = total * progress.clamp(0.0, 1.0);

    canvas.save();
    canvas.translate(0, dy);
    canvas.scale(scale);

    final Paint fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final double baseWidth = strokeWidth / scale;

    for (final Stroke stroke in strokes) {
      if (target <= 0) break;
      final double visible = math.min(target, stroke.length);
      target -= stroke.length;
      final List<Offset> points = stroke.take(visible);
      if (points.isEmpty) continue;
      if (points.length == 1 || visible < 0.5) {
        // 起笔瞬间画一个圆点，避免出现断裂的小线段。
        canvas.drawCircle(points.first, baseWidth * 0.32, fill);
        continue;
      }
      _fillTaperedStroke(canvas, points, baseWidth, fill);
    }
    canvas.restore();
  }

  /// 把折线扩成带宽度变化的闭合轮廓并填充，形成笔锋。
  void _fillTaperedStroke(
    Canvas canvas,
    List<Offset> points,
    double baseWidth,
    Paint fill,
  ) {
    final int count = points.length;
    final List<Offset> left = <Offset>[];
    final List<Offset> right = <Offset>[];
    for (int i = 0; i < count; i++) {
      final Offset previous = points[i == 0 ? 0 : i - 1];
      final Offset next = points[i == count - 1 ? count - 1 : i + 1];
      final Offset tangent = next - previous;
      final double magnitude = tangent.distance;
      final Offset normal = magnitude <= 0.0001
          ? const Offset(0, 1)
          : Offset(-tangent.dy / magnitude, tangent.dx / magnitude);
      final double t = count == 1 ? 0 : i / (count - 1);
      final double halfWidth = baseWidth * 0.5 * _brushScale(t);
      left.add(points[i] + normal * halfWidth);
      right.add(points[i] - normal * halfWidth);
    }
    final Path outline = Path()..moveTo(left.first.dx, left.first.dy);
    for (int i = 1; i < count; i++) {
      outline.lineTo(left[i].dx, left[i].dy);
    }
    for (int i = count - 1; i >= 0; i--) {
      outline.lineTo(right[i].dx, right[i].dy);
    }
    outline.close();
    canvas.drawPath(outline, fill);

    // 收笔处补一个半圆，避免写出平头。
    final double endWidth = baseWidth * 0.5 * _brushScale(1);
    canvas.drawCircle(points.last, endWidth, fill);
  }

  @override
  bool shouldRepaint(SplashHandwritingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
