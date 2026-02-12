import 'dart:ui';

import 'package:flame/components.dart';

import '../crowd_runner_game.dart';

class Bridge extends PositionComponent
    with HasGameReference<CrowdRunnerGame> {
  double _scrollOffset = 0;

  @override
  int get priority => -5;

  @override
  void update(double dt) {
    super.update(dt);
    if (game.state == PlayState.playing) {
      _scrollOffset += game.gameSpeed * dt;
      _scrollOffset %= 100;
    }
  }

  @override
  void render(Canvas canvas) {
    final w = game.size.x;
    final h = game.size.y;
    if (w <= 0 || h <= 0) return;

    final vy = game.vanishY;
    final shake = game.shakeOffset;
    if (shake.x != 0 || shake.y != 0) {
      canvas.save();
      canvas.translate(shake.x, shake.y);
    }

    // --- SKY gradient ---
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, vy + 40),
      Paint()
        ..shader = Gradient.linear(
          Offset.zero,
          Offset(0, vy + 40),
          [const Color(0xFF42A5F5), const Color(0xFFB3E5FC)],
        ),
    );

    // Sun with glow
    canvas.drawCircle(Offset(w * 0.8, vy * 0.3), 35, Paint()..color = const Color(0x22FFF176));
    canvas.drawCircle(Offset(w * 0.8, vy * 0.3), 22, Paint()..color = const Color(0x55FFF176));
    canvas.drawCircle(Offset(w * 0.8, vy * 0.3), 14, Paint()..color = const Color(0xDDFFEE58));

    // Clouds
    _drawCloud(canvas, w * 0.1, vy * 0.28, 58);
    _drawCloud(canvas, w * 0.48, vy * 0.14, 78);
    _drawCloud(canvas, w * 0.78, vy * 0.52, 50);

    // Hills
    _drawHills(canvas, w, vy);

    // --- GREEN GROUND ---
    canvas.drawRect(Rect.fromLTWH(0, vy - 3, w, h - vy + 3), Paint()..color = const Color(0xFF6BBF3B));

    // --- ROAD with smooth curved top ---
    final topL = Offset(game.roadLeftAt(vy + 8), vy + 8);
    final topR = Offset(game.roadRightAt(vy + 8), vy + 8);
    final botL = Offset(game.roadLeftAt(h), h);
    final botR = Offset(game.roadRightAt(h), h);

    // Road surface with gradient (lighter center, darker edges = 3D)
    final roadPath = Path()
      ..moveTo(botL.dx, h)
      ..lineTo(topL.dx, topL.dy)
      ..quadraticBezierTo(w / 2, vy - 8, topR.dx, topR.dy)
      ..lineTo(botR.dx, h)
      ..close();

    // Base road color
    canvas.drawPath(roadPath, Paint()..color = const Color(0xFFBBBBBB));

    // Lighter center strip (3D lighting)
    final centerStripPath = Path();
    for (int i = 0; i <= 30; i++) {
      final t = i / 30.0;
      final y = (vy + 8) + (h - vy - 8) * t;
      final left = game.roadLeftAt(y);
      final right = game.roadRightAt(y);
      final cLeft = left + (right - left) * 0.25;
      if (i == 0) {
        centerStripPath.moveTo(cLeft, y);
      } else {
        centerStripPath.lineTo(cLeft, y);
      }
    }
    for (int i = 30; i >= 0; i--) {
      final t = i / 30.0;
      final y = (vy + 8) + (h - vy - 8) * t;
      final left = game.roadLeftAt(y);
      final right = game.roadRightAt(y);
      final cRight = left + (right - left) * 0.75;
      centerStripPath.lineTo(cRight, y);
    }
    centerStripPath.close();
    canvas.drawPath(centerStripPath, Paint()..color = const Color(0xFFD0D0D0));

    // Grass strips along road edges (soft transition)
    for (int i = 0; i < 35; i++) {
      final t = i / 35.0;
      final y = vy + (h - vy) * t;
      final left = game.roadLeftAt(y);
      final right = game.roadRightAt(y);
      final stripH = (h - vy) / 35.0 + 1;
      final stripW = 8 * (0.2 + t * 0.8);
      canvas.drawRect(
        Rect.fromLTWH(left - stripW, y, stripW, stripH),
        Paint()..color = const Color(0xFF7EC850),
      );
      canvas.drawRect(
        Rect.fromLTWH(right, y, stripW, stripH),
        Paint()..color = const Color(0xFF7EC850),
      );
    }

    // Road white edge lines
    final edgePaint = Paint()
      ..color = const Color(0xEEFFFFFF)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(topL, botL, edgePaint);
    canvas.drawLine(topR, botR, edgePaint);
    // Smooth curved top edge
    final topEdge = Path()
      ..moveTo(topL.dx, topL.dy)
      ..quadraticBezierTo(w / 2, vy - 8, topR.dx, topR.dy);
    canvas.drawPath(
      topEdge,
      Paint()
        ..color = const Color(0xEEFFFFFF)
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    // Scrolling road marks
    _drawScrollingMarks(canvas, h, vy);

    // Center dashed line
    _drawCenterLine(canvas, h, vy);

    // Speed lines
    if (game.state == PlayState.playing) {
      _drawSpeedLines(canvas, h, vy);
    }

    if (shake.x != 0 || shake.y != 0) canvas.restore();
  }

  void _drawHills(Canvas canvas, double w, double vy) {
    canvas.drawPath(
      Path()
        ..moveTo(0, vy + 5)
        ..quadraticBezierTo(w * 0.18, vy - 40, w * 0.38, vy + 2)
        ..quadraticBezierTo(w * 0.58, vy - 25, w, vy + 5)
        ..close(),
      Paint()..color = const Color(0xFF9CCC65),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, vy + 5)
        ..quadraticBezierTo(w * 0.3, vy - 20, w * 0.6, vy + 3)
        ..quadraticBezierTo(w * 0.85, vy - 35, w, vy + 5)
        ..close(),
      Paint()..color = const Color(0xFF8BC34A),
    );
  }

  void _drawCenterLine(Canvas canvas, double h, double vy) {
    final dashPaint = Paint()
      ..color = const Color(0x77FFFFFF)
      ..strokeWidth = 2;
    final roadLen = h - vy;

    for (int i = 0; i < 20; i++) {
      final scrollT = (i / 20.0 + _scrollOffset / roadLen) % 1.0;
      if (scrollT < 0.02) continue;
      final y1 = vy + roadLen * scrollT;
      final nextT = ((i + 0.4) / 20.0 + _scrollOffset / roadLen) % 1.0;
      final y2 = (vy + roadLen * nextT).clamp(vy, h);
      if (y1 < vy || y1 > h) continue;
      canvas.drawLine(Offset(game.size.x / 2, y1), Offset(game.size.x / 2, y2), dashPaint);
    }
  }

  void _drawScrollingMarks(Canvas canvas, double h, double vy) {
    final markPaint = Paint()..color = const Color(0x14000000);
    final roadLen = h - vy;

    for (int i = 0; i < 24; i++) {
      final scrollT = (i / 24.0 + _scrollOffset / roadLen) % 1.0;
      if (scrollT < 0.02) continue;
      final y = vy + roadLen * scrollT;
      if (y < vy || y > h) continue;
      final left = game.roadLeftAt(y);
      final right = game.roadRightAt(y);
      final t = (y - vy) / roadLen;
      canvas.drawRect(
        Rect.fromLTWH(left + 4, y, right - left - 8, 1.5 + t * 4),
        markPaint,
      );
    }
  }

  void _drawSpeedLines(Canvas canvas, double h, double vy) {
    final speedPaint = Paint()
      ..color = const Color(0x28FFFFFF)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final roadLen = h - vy;

    for (int i = 0; i < 10; i++) {
      final scrollT = (i / 10.0 + _scrollOffset * 2 / roadLen) % 1.0;
      if (scrollT < 0.05) continue;
      final y = vy + roadLen * scrollT;
      if (y < vy || y > h) continue;
      final left = game.roadLeftAt(y);
      final right = game.roadRightAt(y);
      final t = (y - vy) / roadLen;
      final lineLen = 15 + t * 30;
      canvas.drawLine(Offset(left + 8, y), Offset(left + 8, y + lineLen), speedPaint);
      canvas.drawLine(Offset(right - 8, y), Offset(right - 8, y + lineLen), speedPaint);
    }
  }

  void _drawCloud(Canvas canvas, double x, double y, double size) {
    final paint = Paint()..color = const Color(0xBBFFFFFF);
    canvas.drawOval(Rect.fromCenter(center: Offset(x, y), width: size, height: size * 0.4), paint);
    canvas.drawOval(Rect.fromCenter(center: Offset(x - size * 0.28, y + 3), width: size * 0.55, height: size * 0.3), paint);
    canvas.drawOval(Rect.fromCenter(center: Offset(x + size * 0.28, y + 2), width: size * 0.5, height: size * 0.28), paint);
  }
}
