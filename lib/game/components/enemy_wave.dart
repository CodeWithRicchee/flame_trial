import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/text.dart';

import '../crowd_runner_game.dart';
import 'projectile.dart';

enum EnemyType { normal, archer, bomber, giant, shielded }

class _EnemyBlob {
  double ox, oy, phase;
  double sizeMul;
  double scatterVx, scatterVy;
  _EnemyBlob(
      {required this.ox,
      required this.oy,
      required this.phase,
      this.sizeMul = 1.0})
      : scatterVx = 0,
        scatterVy = 0;
}

class EnemyWave extends PositionComponent
    with HasGameReference<CrowdRunnerGame> {
  int count;
  final EnemyType type;
  bool _defeated = false;
  double _animTime = 0;
  double _defeatAnim = 0;
  double _warningGlow = 0;
  double _shootTimer = 0;
  final List<_EnemyBlob> _blobs = [];
  final Random _rng = Random();

  // Shield enemies need extra hits
  int _shieldHP = 2;

  Color get _mainColor {
    switch (type) {
      case EnemyType.normal:
        return const Color(0xFFE53935);
      case EnemyType.archer:
        return const Color(0xFF7B1FA2);
      case EnemyType.bomber:
        return const Color(0xFFE65100);
      case EnemyType.giant:
        return const Color(0xFF880E4F);
      case EnemyType.shielded:
        return const Color(0xFF37474F);
    }
  }

  Color get _lightColor {
    switch (type) {
      case EnemyType.normal:
        return const Color(0xFFEF5350);
      case EnemyType.archer:
        return const Color(0xFFAB47BC);
      case EnemyType.bomber:
        return const Color(0xFFFF9800);
      case EnemyType.giant:
        return const Color(0xFFAD1457);
      case EnemyType.shielded:
        return const Color(0xFF78909C);
    }
  }

  Color get _darkColor {
    switch (type) {
      case EnemyType.normal:
        return const Color(0xFFC62828);
      case EnemyType.archer:
        return const Color(0xFF4A148C);
      case EnemyType.bomber:
        return const Color(0xFFBF360C);
      case EnemyType.giant:
        return const Color(0xFF560027);
      case EnemyType.shielded:
        return const Color(0xFF263238);
    }
  }

  Color get _badgeColor {
    switch (type) {
      case EnemyType.normal:
        return const Color(0xFFB71C1C);
      case EnemyType.archer:
        return const Color(0xFF4A148C);
      case EnemyType.bomber:
        return const Color(0xFFBF360C);
      case EnemyType.giant:
        return const Color(0xFF880E4F);
      case EnemyType.shielded:
        return const Color(0xFF263238);
    }
  }

  EnemyWave({required this.count, this.type = EnemyType.normal});

  double get _radius {
    if (type == EnemyType.giant) return (count * 8.0).clamp(25.0, 50.0);
    if (count <= 3) return 18;
    if (count <= 10) return 30;
    if (count <= 30) return 44;
    if (count <= 80) return 56;
    return 68;
  }

  @override
  Future<void> onLoad() async {
    _rebuild();
  }

  void _rebuild() {
    _blobs.clear();
    if (type == EnemyType.giant) {
      _blobs.add(_EnemyBlob(ox: 0, oy: 0, phase: 0, sizeMul: 2.8));
      return;
    }
    final n = min(count, 60);
    final r = _radius;
    for (int i = 0; i < n; i++) {
      final angle = i * 2.4;
      final dist = n <= 1 ? 0.0 : sqrt(i / n) * r;
      _blobs.add(_EnemyBlob(
        ox: cos(angle) * dist,
        oy: sin(angle) * dist * 0.45,
        phase: _rng.nextDouble() * pi * 2,
        sizeMul: 0.85 + _rng.nextDouble() * 0.3,
      ));
    }
  }

  void defeat() {
    if (type == EnemyType.shielded && _shieldHP > 1) {
      _shieldHP--;
      count = (count * 0.6).floor().clamp(1, 999);
      _rebuild();
      game.triggerShake(4);
      game.particles.burstAt(
        Vector2(position.x, position.y),
        count: 20,
        color: const Color(0xFF90A4AE),
      );
      return;
    }
    _defeated = true;
    _defeatAnim = 0;
    for (final b in _blobs) {
      final angle = _rng.nextDouble() * pi * 2;
      final speed = _rng.nextDouble() * 200 + 100;
      b.scatterVx = cos(angle) * speed;
      b.scatterVy = sin(angle) * speed - 150;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_defeated) {
      _defeatAnim += dt * 2.5;
      for (final b in _blobs) {
        b.ox += b.scatterVx * dt;
        b.oy += b.scatterVy * dt;
        b.scatterVy += 400 * dt;
      }
      if (_defeatAnim > 1.2) removeFromParent();
      return;
    }

    if (game.state != PlayState.playing) return;

    _animTime += dt * 9;
    _warningGlow += dt * 6;

    // Perspective-based speed (accelerates as it approaches)
    final t = game.perspT(position.y);
    final speedMul = 0.2 + 1.6 * t * t;
    position.y += (game.gameSpeed + 80) * speedMul * dt;

    // Center on road
    final left = game.roadLeftAt(position.y);
    final right = game.roadRightAt(position.y);
    position.x = (left + right) / 2;

    // Archers shoot arrows
    if (type == EnemyType.archer && position.y > game.vanishY + 60) {
      _shootTimer += dt;
      if (_shootTimer >= 2.2) {
        _shootTimer = 0;
        final arrow = Projectile(
          type: ProjectileType.arrow,
          startPos: Vector2(position.x, position.y + 10),
        );
        game.add(arrow);
      }
    }

    // Bombers drop bombs
    if (type == EnemyType.bomber && position.y > game.vanishY + 80) {
      _shootTimer += dt;
      if (_shootTimer >= 3.0) {
        _shootTimer = 0;
        final bomb = Projectile(
          type: ProjectileType.bomb,
          startPos: Vector2(position.x, position.y + 10),
        );
        game.add(bomb);
      }
    }

    // Clash with player
    if (position.y > game.playerY - 25 && !_defeated) {
      game.onEnemyClash(this);
    }

    if (position.y > game.size.y + 80) removeFromParent();
  }

  @override
  int get priority => 8;

  @override
  void render(Canvas canvas) {
    if (_defeated) {
      _renderDefeat(canvas);
      return;
    }
    if (position.y < game.vanishY) return;

    final s = game.scaleAt(position.y);

    // Warning glow
    final distToPlayer = game.playerY - position.y;
    if (distToPlayer < 250 && distToPlayer > 0) {
      final glowAlpha = ((1.0 - distToPlayer / 250) *
              40 *
              (0.5 + 0.5 * sin(_warningGlow)))
          .toInt()
          .clamp(0, 60);
      canvas.drawCircle(
        Offset.zero,
        _radius * s * 1.5,
        Paint()..color = Color.fromARGB(glowAlpha, 255, 0, 0),
      );
    }

    canvas.save();
    canvas.scale(s, s);

    final sorted = List<_EnemyBlob>.from(_blobs)
      ..sort((a, b) => a.oy.compareTo(b.oy));

    for (final b in sorted) {
      _drawBlob(canvas, b);
    }

    _drawBadge(canvas, 0, -_radius - 22);

    // Type icon above badge
    if (type != EnemyType.normal) {
      _drawTypeIcon(canvas, 0, -_radius - 42);
    }

    canvas.restore();
  }

  void _drawBlob(Canvas canvas, _EnemyBlob b) {
    final sm = b.sizeMul;
    final x = b.ox;
    final bounce = sin(_animTime + b.phase) * 2.5;
    final y = b.oy + bounce;

    // Shadow
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(x, b.oy + 7 * sm),
          width: 12 * sm,
          height: 4.5 * sm),
      Paint()..color = const Color(0x33000000),
    );

    // Legs
    final legSwing = sin(_animTime + b.phase) * 4;
    final legPaint = Paint()
      ..color = _darkColor
      ..strokeWidth = 2.2 * sm
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x - 2 * sm, y + 4 * sm),
        Offset(x - 3 * sm + legSwing, y + 8 * sm), legPaint);
    canvas.drawLine(Offset(x + 2 * sm, y + 4 * sm),
        Offset(x + 3 * sm - legSwing, y + 8 * sm), legPaint);

    // Body
    canvas.drawCircle(Offset(x, y), 7 * sm, Paint()..color = _mainColor);
    canvas.drawCircle(
        Offset(x - 2 * sm, y - 2 * sm), 3 * sm, Paint()..color = _lightColor);

    // Arms
    final armSwing = cos(_animTime + b.phase) * 2.5;
    final armPaint = Paint()
      ..color = _mainColor
      ..strokeWidth = 2.2 * sm
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x - 6 * sm, y - 1.5 * sm),
        Offset(x - 8 * sm, y + armSwing * sm), armPaint);
    canvas.drawLine(Offset(x + 6 * sm, y - 1.5 * sm),
        Offset(x + 8 * sm, y - armSwing * sm), armPaint);

    // Weapon in hand for archer
    if (type == EnemyType.archer) {
      final bowPaint = Paint()
        ..color = const Color(0xFF8D6E63)
        ..strokeWidth = 1.5 * sm
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCenter(
            center: Offset(x + 10 * sm, y - armSwing * sm),
            width: 8 * sm,
            height: 14 * sm),
        -pi / 2,
        pi,
        false,
        bowPaint,
      );
      canvas.drawLine(
        Offset(x + 10 * sm, y - armSwing * sm - 7 * sm),
        Offset(x + 10 * sm, y - armSwing * sm + 7 * sm),
        Paint()
          ..color = const Color(0xFFFFFFFF)
          ..strokeWidth = 0.8 * sm,
      );
    } else if (type == EnemyType.bomber) {
      // Bomb in hand
      canvas.drawCircle(
        Offset(x + 9 * sm, y - armSwing * sm),
        3 * sm,
        Paint()..color = const Color(0xFF333333),
      );
      canvas.drawCircle(
        Offset(x + 11 * sm, y - armSwing * sm - 3 * sm),
        1.5 * sm * (0.5 + 0.5 * sin(_animTime * 3)),
        Paint()..color = const Color(0xFFFFAB40),
      );
    }

    // Shield armor for shielded type
    if (type == EnemyType.shielded) {
      canvas.drawCircle(
        Offset(x, y),
        8.5 * sm,
        Paint()
          ..color = const Color(0xFF90A4AE)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 * sm,
      );
    }

    // Head
    canvas.drawCircle(Offset(x, y - 9.5 * sm), 4 * sm,
        Paint()..color = const Color(0xFFFFAB91));

    // Angry eyes
    final eyePaint = Paint()
      ..color = const Color(0xFF333333)
      ..strokeWidth = 1.2 * sm
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x - 2.5 * sm, y - 10.5 * sm),
        Offset(x - 0.5 * sm, y - 9.5 * sm), eyePaint);
    canvas.drawLine(Offset(x + 0.5 * sm, y - 9.5 * sm),
        Offset(x + 2.5 * sm, y - 10.5 * sm), eyePaint);

    // Giant has a crown
    if (type == EnemyType.giant) {
      final crownY = y - 14 * sm;
      final crownPath = Path()
        ..moveTo(x - 5 * sm, crownY)
        ..lineTo(x - 4 * sm, crownY - 5 * sm)
        ..lineTo(x - 1.5 * sm, crownY - 2 * sm)
        ..lineTo(x, crownY - 6 * sm)
        ..lineTo(x + 1.5 * sm, crownY - 2 * sm)
        ..lineTo(x + 4 * sm, crownY - 5 * sm)
        ..lineTo(x + 5 * sm, crownY)
        ..close();
      canvas.drawPath(crownPath, Paint()..color = const Color(0xFFFFD700));
    }
  }

  void _drawTypeIcon(Canvas canvas, double x, double y) {
    switch (type) {
      case EnemyType.archer:
        canvas.drawLine(
          Offset(x - 6, y),
          Offset(x + 6, y),
          Paint()
            ..color = const Color(0xFF7B1FA2)
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round,
        );
        final head = Path()
          ..moveTo(x + 8, y)
          ..lineTo(x + 3, y - 3)
          ..lineTo(x + 3, y + 3)
          ..close();
        canvas.drawPath(head, Paint()..color = const Color(0xFF7B1FA2));
      case EnemyType.bomber:
        canvas.drawCircle(
            Offset(x, y), 5, Paint()..color = const Color(0xFF333333));
        canvas.drawCircle(
            Offset(x + 4, y - 5), 2, Paint()..color = const Color(0xFFFFAB40));
      case EnemyType.giant:
        final cp = Path()
          ..moveTo(x - 6, y + 2)
          ..lineTo(x - 5, y - 4)
          ..lineTo(x - 2, y - 1)
          ..lineTo(x, y - 5)
          ..lineTo(x + 2, y - 1)
          ..lineTo(x + 5, y - 4)
          ..lineTo(x + 6, y + 2)
          ..close();
        canvas.drawPath(cp, Paint()..color = const Color(0xFFFFD700));
      case EnemyType.shielded:
        canvas.drawCircle(
            Offset(x, y), 6, Paint()..color = const Color(0xFF90A4AE));
        canvas.drawCircle(
          Offset(x, y),
          6,
          Paint()
            ..color = const Color(0xFFFFFFFF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      default:
        break;
    }
  }

  void _drawBadge(Canvas canvas, double x, double y) {
    final text = type == EnemyType.giant ? '${count}x' : '$count';
    final badgeW = max(36.0, text.length * 12.0 + 18);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(x, y + 2), width: badgeW, height: 28),
        const Radius.circular(14),
      ),
      Paint()..color = const Color(0x44000000),
    );

    final rrect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(x, y), width: badgeW, height: 28),
      const Radius.circular(14),
    );
    canvas.drawRRect(rrect, Paint()..color = _badgeColor);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final tp = TextPaint(
      style: const TextStyle(
        color: Color(0xFFFFFFFF),
        fontSize: 15,
        fontWeight: FontWeight.w900,
      ),
    );
    tp.render(canvas, text, Vector2(x, y), anchor: Anchor.center);
  }

  void _renderDefeat(Canvas canvas) {
    final a = ((1.0 - _defeatAnim / 1.2) * 255).clamp(0.0, 255.0).toInt();
    final bodyPaint = Paint()..color = _mainColor.withAlpha(a);
    final headPaint = Paint()..color = Color.fromARGB(a, 255, 171, 145);

    for (final b in _blobs) {
      canvas.drawCircle(Offset(b.ox, b.oy), 5 * b.sizeMul, bodyPaint);
      canvas.drawCircle(
          Offset(b.ox, b.oy - 7 * b.sizeMul), 3 * b.sizeMul, headPaint);
    }
  }
}
