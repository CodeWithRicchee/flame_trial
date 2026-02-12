import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/text.dart';

import '../crowd_runner_game.dart';

enum CollectibleType { coin, gem, shield, obstacle, magnet }

class Collectible extends PositionComponent
    with HasGameReference<CrowdRunnerGame> {
  final CollectibleType type;
  double roadFraction;
  double _anim = 0;
  bool _collected = false;
  double _collectAnim = 0;

  Collectible({required this.type, required this.roadFraction});

  @override
  int get priority => 7;

  void collect() {
    if (_collected) return;
    _collected = true;
    game.onCollectibleHit(this);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _anim += dt;

    if (_collected) {
      _collectAnim += dt * 5;
      if (_collectAnim > 1) removeFromParent();
      return;
    }

    if (game.state != PlayState.playing) return;

    // Perspective speed - accelerates as it approaches
    final t = game.perspT(position.y);
    final speedMul = 0.2 + 1.6 * t * t;
    position.y += game.gameSpeed * speedMul * dt;

    // Perspective position
    final left = game.roadLeftAt(position.y);
    final right = game.roadRightAt(position.y);
    position.x = left + (right - left) * roadFraction;

    // Magnet: get attracted to player when nearby
    if (game.hasMagnet &&
        (type == CollectibleType.coin || type == CollectibleType.gem)) {
      final dx = game.playerCrowd.centerX - position.x;
      final dy = game.playerY - position.y;
      final dist = sqrt(dx * dx + dy * dy);
      if (dist < 150 && dist > 5) {
        position.x += dx / dist * 400 * dt;
        position.y += dy / dist * 400 * dt;
      }
    }

    if (position.y > game.size.y + 50) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    if (position.y < game.vanishY) return;

    final s = game.scaleAt(position.y);

    if (_collected) {
      _renderCollected(canvas, s);
      return;
    }

    switch (type) {
      case CollectibleType.coin:
        _renderCoin(canvas, s);
      case CollectibleType.gem:
        _renderGem(canvas, s);
      case CollectibleType.shield:
        _renderShield(canvas, s);
      case CollectibleType.obstacle:
        _renderObstacle(canvas, s);
      case CollectibleType.magnet:
        _renderMagnet(canvas, s);
    }
  }

  void _renderCoin(Canvas canvas, double s) {
    final r = 11 * s;
    final bob = sin(_anim * 4) * 3 * s;
    final spin = cos(_anim * 3);

    // Shadow
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(0, bob + r + 4 * s),
          width: r * 1.4,
          height: r * 0.4),
      Paint()..color = const Color(0x22000000),
    );

    // Coin body
    final coinW = r * 2 * spin.abs().clamp(0.3, 1.0);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, bob), width: coinW, height: r * 2),
      Paint()..color = const Color(0xFFFFD700),
    );
    // Highlight
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(-coinW * 0.15, bob - r * 0.3),
          width: coinW * 0.4,
          height: r * 0.6),
      Paint()..color = const Color(0xFFFFE082),
    );
    // Dollar sign
    if (spin > 0.3) {
      final tp = TextPaint(
        style: TextStyle(
          color: const Color(0xFFE6A800),
          fontSize: 12 * s,
          fontWeight: FontWeight.w900,
        ),
      );
      tp.render(canvas, '\$', Vector2(0, bob), anchor: Anchor.center);
    }
  }

  void _renderGem(Canvas canvas, double s) {
    final r = 13 * s;
    final bob = sin(_anim * 3) * 4 * s;
    final sparkle = (sin(_anim * 8) * 0.3 + 0.7);

    // Shadow
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(0, bob + r + 4 * s),
          width: r * 1.2,
          height: r * 0.3),
      Paint()..color = const Color(0x22000000),
    );

    // Glow
    canvas.drawCircle(
      Offset(0, bob),
      r * 1.3,
      Paint()..color = Color.fromARGB((sparkle * 30).toInt(), 156, 39, 176),
    );

    // Diamond shape
    final path = Path()
      ..moveTo(0, bob - r)
      ..lineTo(r * 0.7, bob)
      ..lineTo(0, bob + r * 0.7)
      ..lineTo(-r * 0.7, bob)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFF9C27B0));

    // Highlight
    final hlPath = Path()
      ..moveTo(0, bob - r)
      ..lineTo(r * 0.3, bob - r * 0.2)
      ..lineTo(0, bob)
      ..lineTo(-r * 0.3, bob - r * 0.2)
      ..close();
    canvas.drawPath(hlPath, Paint()..color = const Color(0xFFCE93D8));
  }

  void _renderShield(Canvas canvas, double s) {
    final r = 14 * s;
    final bob = sin(_anim * 3) * 3 * s;
    final pulse = 1.0 + sin(_anim * 5) * 0.1;

    // Glow
    canvas.drawCircle(
      Offset(0, bob),
      r * 1.5 * pulse,
      Paint()..color = const Color(0x3300E676),
    );
    canvas.drawCircle(
      Offset(0, bob),
      r * 1.2 * pulse,
      Paint()..color = const Color(0x5500E676),
    );

    // Shield shape
    final shieldPath = Path()
      ..moveTo(0, bob - r)
      ..quadraticBezierTo(r, bob - r * 0.5, r * 0.8, bob + r * 0.3)
      ..quadraticBezierTo(0, bob + r * 1.1, 0, bob + r)
      ..quadraticBezierTo(0, bob + r * 1.1, -r * 0.8, bob + r * 0.3)
      ..quadraticBezierTo(-r, bob - r * 0.5, 0, bob - r)
      ..close();
    canvas.drawPath(shieldPath, Paint()..color = const Color(0xFF00E676));
    canvas.drawPath(
      shieldPath,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * s,
    );

    // Plus icon
    final iconPaint = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..strokeWidth = 3 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        Offset(0, bob - r * 0.3), Offset(0, bob + r * 0.3), iconPaint);
    canvas.drawLine(
        Offset(-r * 0.3, bob), Offset(r * 0.3, bob), iconPaint);
  }

  void _renderObstacle(Canvas canvas, double s) {
    final roadLeft = game.roadLeftAt(position.y);
    final roadRight = game.roadRightAt(position.y);
    final localLeft = roadLeft - position.x;
    final localRight = roadRight - position.x;

    final barH = 18 * s;

    // Barrier bar
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(localLeft + 4, -barH / 2, localRight - 4, barH / 2),
        Radius.circular(4 * s),
      ),
      Paint()..color = const Color(0xFFFF6F00),
    );

    // Warning stripes
    final stripeW = 12 * s;
    for (double x = localLeft + 6; x < localRight - 6; x += stripeW * 2) {
      canvas.drawRect(
        Rect.fromLTWH(x, -barH / 2 + 2, stripeW, barH - 4),
        Paint()..color = const Color(0xFF333333),
      );
    }

    // Posts
    final postPaint = Paint()..color = const Color(0xFF555555);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(localLeft + 8, 0),
            width: 6 * s,
            height: barH + 10 * s),
        Radius.circular(2 * s),
      ),
      postPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(localRight - 8, 0),
            width: 6 * s,
            height: barH + 10 * s),
        Radius.circular(2 * s),
      ),
      postPaint,
    );
  }

  void _renderMagnet(Canvas canvas, double s) {
    final r = 14 * s;
    final bob = sin(_anim * 4) * 3 * s;
    final pulse = 1.0 + sin(_anim * 6) * 0.12;

    // Magnetic field glow
    canvas.drawCircle(
      Offset(0, bob),
      r * 1.6 * pulse,
      Paint()..color = const Color(0x22FF1744),
    );
    canvas.drawCircle(
      Offset(0, bob),
      r * 1.2 * pulse,
      Paint()..color = const Color(0x44FF1744),
    );

    // U-shape magnet body
    final magnetPath = Path()
      ..moveTo(-r * 0.6, bob - r * 0.5)
      ..lineTo(-r * 0.6, bob + r * 0.2)
      ..quadraticBezierTo(-r * 0.6, bob + r * 0.8, 0, bob + r * 0.8)
      ..quadraticBezierTo(r * 0.6, bob + r * 0.8, r * 0.6, bob + r * 0.2)
      ..lineTo(r * 0.6, bob - r * 0.5);
    canvas.drawPath(
      magnetPath,
      Paint()
        ..color = const Color(0xFFE53935)
        ..strokeWidth = 5 * s
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    // Tips (silver)
    canvas.drawLine(
      Offset(-r * 0.6, bob - r * 0.5),
      Offset(-r * 0.6, bob - r * 0.8),
      Paint()
        ..color = const Color(0xFFBDBDBD)
        ..strokeWidth = 5 * s
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(r * 0.6, bob - r * 0.5),
      Offset(r * 0.6, bob - r * 0.8),
      Paint()
        ..color = const Color(0xFFBDBDBD)
        ..strokeWidth = 5 * s
        ..strokeCap = StrokeCap.round,
    );
  }

  void _renderCollected(Canvas canvas, double s) {
    final a = ((1.0 - _collectAnim) * 255).clamp(0.0, 255.0).toInt();
    final expand = 1.0 + _collectAnim * 2;

    Color c;
    switch (type) {
      case CollectibleType.coin:
        c = const Color(0xFFFFD700);
      case CollectibleType.gem:
        c = const Color(0xFF9C27B0);
      case CollectibleType.shield:
        c = const Color(0xFF00E676);
      case CollectibleType.obstacle:
        c = const Color(0xFFFF6F00);
      case CollectibleType.magnet:
        c = const Color(0xFFE53935);
    }

    canvas.drawCircle(
      Offset.zero,
      15 * s * expand,
      Paint()..color = c.withAlpha(a),
    );

    // Score popup
    if (type != CollectibleType.obstacle) {
      String score;
      switch (type) {
        case CollectibleType.gem:
          score = '+200';
        case CollectibleType.shield:
          score = 'SHIELD!';
        case CollectibleType.magnet:
          score = 'MAGNET!';
        default:
          score = '+50';
      }
      final tp = TextPaint(
        style: TextStyle(
          color: Color.fromARGB(a, 255, 255, 255),
          fontSize: 14 * s,
          fontWeight: FontWeight.w900,
        ),
      );
      tp.render(canvas, score, Vector2(0, -20 * _collectAnim * s),
          anchor: Anchor.center);
    }
  }
}
