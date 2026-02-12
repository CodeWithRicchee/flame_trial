import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../crowd_runner_game.dart';

class _Particle {
  double x, y, vx, vy, life, maxLife, size;
  Color color;
  bool isSquare;
  _Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.size,
    required this.color,
    this.isSquare = false,
  }) : maxLife = life;
}

class GameParticleSystem extends Component
    with HasGameReference<CrowdRunnerGame> {
  final List<_Particle> _particles = [];
  final Random _rng = Random();

  @override
  int get priority => 100;

  void clear() => _particles.clear();

  void burstAt(Vector2 pos,
      {int count = 30, Color color = const Color(0xFFFFAB40)}) {
    for (int i = 0; i < count; i++) {
      final angle = _rng.nextDouble() * pi * 2;
      final speed = _rng.nextDouble() * 250 + 60;
      _particles.add(_Particle(
        x: pos.x + _rng.nextDouble() * 12 - 6,
        y: pos.y + _rng.nextDouble() * 12 - 6,
        vx: cos(angle) * speed,
        vy: sin(angle) * speed - 80,
        life: _rng.nextDouble() * 0.6 + 0.3,
        size: _rng.nextDouble() * 6 + 3,
        color: color,
        isSquare: _rng.nextBool(),
      ));
    }
  }

  void trailAt(Vector2 pos, {Color color = const Color(0x552196F3)}) {
    for (int i = 0; i < 2; i++) {
      _particles.add(_Particle(
        x: pos.x + _rng.nextDouble() * 20 - 10,
        y: pos.y + _rng.nextDouble() * 8,
        vx: _rng.nextDouble() * 30 - 15,
        vy: _rng.nextDouble() * 20 + 8,
        life: _rng.nextDouble() * 0.3 + 0.1,
        size: _rng.nextDouble() * 3 + 1.5,
        color: color,
      ));
    }
  }

  void dustAt(Vector2 pos) {
    for (int i = 0; i < 3; i++) {
      _particles.add(_Particle(
        x: pos.x + _rng.nextDouble() * 24 - 12,
        y: pos.y,
        vx: _rng.nextDouble() * 40 - 20,
        vy: -_rng.nextDouble() * 30 - 10,
        life: _rng.nextDouble() * 0.3 + 0.15,
        size: _rng.nextDouble() * 2 + 1,
        color: const Color(0x44999999),
      ));
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    for (int i = _particles.length - 1; i >= 0; i--) {
      final p = _particles[i];
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += 200 * dt; // gravity
      p.vx *= 0.98; // air resistance
      p.life -= dt;
      if (p.life <= 0) _particles.removeAt(i);
    }
  }

  @override
  void render(Canvas canvas) {
    for (final p in _particles) {
      final ratio = (p.life / p.maxLife).clamp(0.0, 1.0);
      final a = (ratio * 255).toInt();
      final paint = Paint()..color = p.color.withAlpha(a);
      final s = p.size * ratio;

      if (p.isSquare) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(p.x, p.y), width: s * 1.4, height: s * 1.4),
            Radius.circular(s * 0.3),
          ),
          paint,
        );
      } else {
        canvas.drawCircle(Offset(p.x, p.y), s, paint);
      }
    }
  }
}
