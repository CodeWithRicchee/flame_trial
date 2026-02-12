import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../crowd_runner_game.dart';

enum ProjectileType { arrow, bomb }

class Projectile extends PositionComponent
    with HasGameReference<CrowdRunnerGame> {
  final ProjectileType type;
  double _anim = 0;
  bool _hit = false;
  double _hitAnim = 0;
  double _explosionRadius = 0;

  Projectile({required this.type, required Vector2 startPos}) {
    position = startPos.clone();
  }

  @override
  int get priority => 9;

  @override
  void update(double dt) {
    super.update(dt);
    _anim += dt;

    if (_hit) {
      _hitAnim += dt * 4;
      if (type == ProjectileType.bomb) {
        _explosionRadius += dt * 300;
      }
      if (_hitAnim > 0.8) removeFromParent();
      return;
    }

    if (game.state != PlayState.playing) return;

    // Perspective speed - accelerates as it approaches
    final t = game.perspT(position.y);
    final speedMul = 0.3 + 1.4 * t * t;

    switch (type) {
      case ProjectileType.arrow:
        position.y += (game.gameSpeed + 200) * speedMul * dt;
      case ProjectileType.bomb:
        position.y += (game.gameSpeed + 100) * speedMul * dt;
    }

    // Slight homing toward player
    final targetX = game.playerCrowd.centerX;
    position.x += (targetX - position.x) * dt * 1.5;

    final left = game.roadLeftAt(position.y);
    final right = game.roadRightAt(position.y);
    position.x = position.x.clamp(left + 10, right - 10);

    // Hit detection
    final crowdX = game.playerCrowd.centerX;
    final crowdY = game.playerY;
    final dx = position.x - crowdX;
    final dy = position.y - crowdY;
    final dist = sqrt(dx * dx + dy * dy);

    final hitRadius = type == ProjectileType.bomb ? 50.0 : 35.0;
    if (dist < hitRadius) {
      _hit = true;
      _onHit();
    }

    if (position.y > game.size.y + 50) removeFromParent();
  }

  void _onHit() {
    if (game.hasShield) {
      game.particles.burstAt(
        Vector2(position.x, position.y),
        count: 15,
        color: const Color(0xFF00E676),
      );
      return;
    }

    switch (type) {
      case ProjectileType.arrow:
        final newCount = (game.playerCrowd.count - 2).clamp(1, 999);
        game.playerCrowd.setCount(newCount);
        game.triggerShake(4);
        game.particles.burstAt(
          Vector2(position.x, position.y),
          count: 12,
          color: const Color(0xFFFF5252),
        );
      case ProjectileType.bomb:
        final newCount = (game.playerCrowd.count - 5).clamp(1, 999);
        game.playerCrowd.setCount(newCount);
        game.triggerShake(8);
        game.particles.burstAt(
          Vector2(position.x, position.y),
          count: 30,
          color: const Color(0xFFFF6F00),
        );
        if (newCount <= 1 && game.playerCrowd.count <= 1) {
          game.gameOver();
        }
    }
  }

  @override
  void render(Canvas canvas) {
    if (position.y < game.vanishY) return;
    final s = game.scaleAt(position.y);

    if (_hit) {
      _renderHit(canvas, s);
      return;
    }

    switch (type) {
      case ProjectileType.arrow:
        _renderArrow(canvas, s);
      case ProjectileType.bomb:
        _renderBomb(canvas, s);
    }
  }

  void _renderArrow(Canvas canvas, double s) {
    final len = 20 * s;
    // Shaft
    canvas.drawLine(
      Offset(0, -len / 2),
      Offset(0, len / 2),
      Paint()
        ..color = const Color(0xFF8D6E63)
        ..strokeWidth = 3 * s
        ..strokeCap = StrokeCap.round,
    );
    // Arrowhead
    final headPath = Path()
      ..moveTo(0, len / 2 + 5 * s)
      ..lineTo(-4 * s, len / 2 - 2 * s)
      ..lineTo(4 * s, len / 2 - 2 * s)
      ..close();
    canvas.drawPath(headPath, Paint()..color = const Color(0xFF455A64));
    // Fletching
    canvas.drawLine(
      Offset(-3 * s, -len / 2),
      Offset(0, -len / 2 + 4 * s),
      Paint()
        ..color = const Color(0xFFE53935)
        ..strokeWidth = 2 * s,
    );
    canvas.drawLine(
      Offset(3 * s, -len / 2),
      Offset(0, -len / 2 + 4 * s),
      Paint()
        ..color = const Color(0xFFE53935)
        ..strokeWidth = 2 * s,
    );
  }

  void _renderBomb(Canvas canvas, double s) {
    final r = 10 * s;
    final bob = sin(_anim * 6) * 2 * s;

    // Shadow
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(0, r + 4 * s), width: r * 1.4, height: r * 0.4),
      Paint()..color = const Color(0x22000000),
    );

    // Bomb body
    canvas.drawCircle(Offset(0, bob), r, Paint()..color = const Color(0xFF333333));
    canvas.drawCircle(
      Offset(-r * 0.25, bob - r * 0.25),
      r * 0.35,
      Paint()..color = const Color(0xFF555555),
    );

    // Fuse
    canvas.drawLine(
      Offset(r * 0.5, bob - r * 0.7),
      Offset(r * 0.8, bob - r * 1.2),
      Paint()
        ..color = const Color(0xFF8D6E63)
        ..strokeWidth = 2 * s
        ..strokeCap = StrokeCap.round,
    );
    // Spark
    final sparkSize = (sin(_anim * 12) * 0.5 + 0.5) * 4 * s;
    canvas.drawCircle(
      Offset(r * 0.8, bob - r * 1.2),
      sparkSize,
      Paint()..color = const Color(0xFFFFAB40),
    );
    canvas.drawCircle(
      Offset(r * 0.8, bob - r * 1.2),
      sparkSize * 0.5,
      Paint()..color = const Color(0xFFFFFF00),
    );
  }

  void _renderHit(Canvas canvas, double s) {
    final a = ((1.0 - _hitAnim / 0.8) * 255).clamp(0.0, 255.0).toInt();

    if (type == ProjectileType.bomb) {
      final r1 = _explosionRadius * 0.5;
      final r2 = _explosionRadius * 0.3;
      canvas.drawCircle(
          Offset.zero, r1, Paint()..color = Color.fromARGB(a ~/ 3, 255, 111, 0));
      canvas.drawCircle(
          Offset.zero, r2, Paint()..color = Color.fromARGB(a ~/ 2, 255, 200, 0));
    } else {
      canvas.drawCircle(
        Offset.zero,
        8 * s * (1 + _hitAnim),
        Paint()..color = Color.fromARGB(a, 255, 82, 82),
      );
    }
  }
}
