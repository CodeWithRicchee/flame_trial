import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/text.dart';

import '../crowd_runner_game.dart';

class _BlobData {
  double ox, oy;
  double phase;
  double vx, vy; // velocity for wobble
  _BlobData({required this.ox, required this.oy, required this.phase})
      : vx = 0,
        vy = 0;
}

class Crowd extends PositionComponent with HasGameReference<CrowdRunnerGame> {
  int _count;
  double centerX = 0;
  double _targetX = 0;
  double _animTime = 0;
  double _scaleAnim = 1.0;
  double _wobble = 0;
  final List<_BlobData> _blobs = [];
  final Random _rng = Random();

  static const Color teamColor = Color(0xFF2196F3);
  static const Color teamLight = Color(0xFF64B5F6);
  static const Color teamDark = Color(0xFF1565C0);
  static const Color skinColor = Color(0xFFFFCC80);

  Crowd({required int initialCount}) : _count = initialCount;

  int get count => _count;
  double get formationRadius => _getRadius();

  double _getRadius() {
    if (_count <= 3) return 22;
    if (_count <= 10) return 34;
    if (_count <= 30) return 50;
    if (_count <= 80) return 65;
    return 80;
  }

  @override
  Future<void> onLoad() async {
    priority = 10;
    _rebuild();
  }

  void reset(int count) {
    _count = count;
    _scaleAnim = 1.0;
    _wobble = 0;
    if (game.size.x > 0) {
      centerX = game.bridgeCenterX;
      _targetX = centerX;
    }
    _rebuild();
  }

  void setCount(int newCount) {
    final grew = newCount > _count;
    _count = newCount.clamp(1, 999);
    _scaleAnim = grew ? 1.4 : 0.8; // pop if grew, shrink if lost
    _rebuild();
  }

  void moveBy(double dx) {
    _targetX = (_targetX + dx).clamp(game.bridgeLeft + 20, game.bridgeRight - 20);
    _wobble = dx.clamp(-8, 8); // wobble from movement
  }

  void _rebuild() {
    _blobs.clear();
    final n = min(_count, 80);
    final r = _getRadius();
    for (int i = 0; i < n; i++) {
      final angle = i * 2.4;
      final dist = n <= 1 ? 0.0 : sqrt(i / n) * r;
      _blobs.add(_BlobData(
        ox: cos(angle) * dist,
        oy: sin(angle) * dist * 0.45,
        phase: _rng.nextDouble() * pi * 2,
      ));
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (game.state == PlayState.playing) {
      _animTime += dt * 9;
    }

    // Smooth movement (inertia)
    if (centerX == 0) centerX = _targetX == 0 ? game.bridgeCenterX : _targetX;
    centerX += (_targetX - centerX) * min(1.0, dt * 14);

    // Wobble decay
    _wobble *= (1.0 - dt * 6).clamp(0.0, 1.0);

    // Scale animation (pop back to 1.0)
    if (_scaleAnim != 1.0) {
      final diff = 1.0 - _scaleAnim;
      _scaleAnim += diff * min(1.0, dt * 5);
      if ((_scaleAnim - 1.0).abs() < 0.01) _scaleAnim = 1.0;
    }
  }

  @override
  void render(Canvas canvas) {
    if (game.size.x <= 0) return;
    final px = centerX == 0 ? game.bridgeCenterX : centerX;
    final py = game.playerY;

    // Shield glow
    if (game.hasShield) {
      final pulse = 1.0 + sin(_animTime * 0.8) * 0.15;
      final shieldR = _getRadius() * pulse + 20;
      canvas.drawCircle(
        Offset(px, py),
        shieldR,
        Paint()..color = const Color(0x2200E676),
      );
      canvas.drawCircle(
        Offset(px, py),
        shieldR * 0.85,
        Paint()..color = const Color(0x3300E676),
      );
    }

    canvas.save();
    canvas.translate(px, py);
    canvas.scale(_scaleAnim, _scaleAnim);

    // Apply wobble tilt
    if (_wobble.abs() > 0.1) {
      canvas.skew(_wobble * 0.008, 0);
    }

    // Sort by Y for depth ordering
    final sorted = List<_BlobData>.from(_blobs)
      ..sort((a, b) => a.oy.compareTo(b.oy));

    for (final b in sorted) {
      _drawBlob(canvas, b);
    }
    canvas.restore();

    // Count badge
    _drawBadge(canvas, px, py - _getRadius() - 28);
  }

  void _drawBlob(Canvas canvas, _BlobData b) {
    final x = b.ox + _wobble * 0.3;
    final bounce = sin(_animTime + b.phase) * 3.0;
    final y = b.oy + bounce;

    // Shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(x, b.oy + 8), width: 14, height: 5),
      Paint()..color = const Color(0x33000000),
    );

    // Legs (simple lines showing running)
    final legSwing = sin(_animTime + b.phase) * 4.5;
    final legPaint = Paint()
      ..color = teamDark
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x - 2, y + 5), Offset(x - 3 + legSwing, y + 9), legPaint);
    canvas.drawLine(Offset(x + 2, y + 5), Offset(x + 3 - legSwing, y + 9), legPaint);

    // Body (large colored circle)
    canvas.drawCircle(Offset(x, y), 8, Paint()..color = teamColor);

    // Body highlight (3D sphere effect)
    canvas.drawCircle(Offset(x - 2.5, y - 2.5), 3.5, Paint()..color = teamLight);

    // Arms (swinging)
    final armSwing = cos(_animTime + b.phase) * 3;
    canvas.drawLine(
      Offset(x - 7, y - 2),
      Offset(x - 9, y + armSwing),
      Paint()
        ..color = teamColor
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(x + 7, y - 2),
      Offset(x + 9, y - armSwing),
      Paint()
        ..color = teamColor
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );

    // Head (skin color, bigger)
    canvas.drawCircle(Offset(x, y - 11), 4.5, Paint()..color = skinColor);

    // Hair
    canvas.drawArc(
      Rect.fromCenter(center: Offset(x, y - 13), width: 9, height: 5.5),
      pi, pi, true,
      Paint()..color = const Color(0xFF5D4037),
    );

    // Eyes (tiny dots)
    canvas.drawCircle(Offset(x - 1.5, y - 11), 0.8, Paint()..color = const Color(0xFF333333));
    canvas.drawCircle(Offset(x + 1.5, y - 11), 0.8, Paint()..color = const Color(0xFF333333));
  }

  void _drawBadge(Canvas canvas, double x, double y) {
    final text = '$_count';
    final badgeW = max(40.0, text.length * 14.0 + 22);

    // Badge shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, y + 2), width: badgeW, height: 30),
        const Radius.circular(15),
      ),
      Paint()..color = const Color(0x44000000),
    );

    final bgPaint = Paint()..color = const Color(0xFF1565C0);
    final borderPaint = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(x, y), width: badgeW, height: 30),
      const Radius.circular(15),
    );
    canvas.drawRRect(rrect, bgPaint);
    canvas.drawRRect(rrect, borderPaint);

    final tp = TextPaint(
      style: const TextStyle(
        color: Color(0xFFFFFFFF),
        fontSize: 17,
        fontWeight: FontWeight.w900,
      ),
    );
    tp.render(canvas, text, Vector2(x, y), anchor: Anchor.center);
  }
}
