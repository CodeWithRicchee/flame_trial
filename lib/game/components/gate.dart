import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/text.dart';

import '../crowd_runner_game.dart';

class GateOption {
  final bool isMultiplier;
  final int value;
  bool get isGood => isMultiplier ? value >= 2 : value > 0;

  String get label {
    if (isMultiplier) return 'x$value';
    if (value > 0) return '+$value';
    return '$value';
  }

  GateOption({required this.isMultiplier, required this.value});
}

class Gate extends PositionComponent
    with HasGameReference<CrowdRunnerGame> {
  final GateOption leftOption;
  final GateOption rightOption;
  bool _collected = false;
  double _collectAnim = 0;
  double _glowTime = 0;
  double _shimmer = 0;

  Gate({required this.leftOption, required this.rightOption});

  factory Gate.random(Random rng) {
    GateOption good;
    GateOption bad;

    if (rng.nextBool()) {
      good = GateOption(isMultiplier: true, value: rng.nextInt(2) + 2);
    } else {
      good = GateOption(isMultiplier: false, value: rng.nextInt(10) + 3);
    }

    if (rng.nextDouble() < 0.3) {
      bad = GateOption(isMultiplier: true, value: 1);
    } else {
      bad = GateOption(isMultiplier: false, value: -(rng.nextInt(5) + 2));
    }

    if (rng.nextBool()) {
      return Gate(leftOption: good, rightOption: bad);
    } else {
      return Gate(leftOption: bad, rightOption: good);
    }
  }

  GateOption getOptionForX(double playerX) {
    return playerX < game.bridgeCenterX ? leftOption : rightOption;
  }

  void collect(double playerX) {
    if (_collected) return;
    _collected = true;
    final option = getOptionForX(playerX);
    game.onGateHit(option);
  }

  @override
  int get priority => 6;

  @override
  void update(double dt) {
    super.update(dt);
    _shimmer += dt * 4;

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
    position.x = game.bridgeCenterX;

    // Glow entrance timer
    _glowTime += dt;

    if (position.y > game.size.y + 80) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    if (_collected && _collectAnim > 0.7) return;
    if (position.y < game.vanishY) return;

    final s = game.scaleAt(position.y);
    final roadLeft = game.roadLeftAt(position.y);
    final roadRight = game.roadRightAt(position.y);

    final lLeft = roadLeft - position.x;
    final lRight = roadRight - position.x;
    final gateH = 55 * s;
    final halfH = gateH / 2;
    final gap = 3 * s;
    final cornerR = Radius.circular(10 * s);

    double alpha = 1.0;
    if (_collected) {
      alpha = (1.0 - _collectAnim / 0.7).clamp(0.0, 1.0);
    }
    final a = (alpha * 255).toInt();

    // Entrance glow (first 0.5 seconds visible)
    if (_glowTime < 0.6 && !_collected) {
      final glowA = ((0.6 - _glowTime) / 0.6 * 50 * alpha).toInt().clamp(0, 50);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(lLeft - 4, -halfH - 4, lRight + 4, halfH + 4),
          Radius.circular(12 * s),
        ),
        Paint()..color = Color.fromARGB(glowA, 255, 255, 255),
      );
    }

    // Left panel
    final lColor = leftOption.isGood ? const Color(0xFF4CAF50) : const Color(0xFFE53935);
    final lDark = leftOption.isGood ? const Color(0xFF2E7D32) : const Color(0xFFB71C1C);
    final lLight = leftOption.isGood ? const Color(0xFF81C784) : const Color(0xFFEF5350);

    // Right panel
    final rColor = rightOption.isGood ? const Color(0xFF4CAF50) : const Color(0xFFE53935);
    final rDark = rightOption.isGood ? const Color(0xFF2E7D32) : const Color(0xFFB71C1C);
    final rLight = rightOption.isGood ? const Color(0xFF81C784) : const Color(0xFFEF5350);

    // --- LEFT PANEL ---
    final leftRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(lLeft, -halfH, -gap, halfH),
      cornerR,
    );
    canvas.drawRRect(leftRect, Paint()..color = lColor.withAlpha(a));
    // Top highlight (3D)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(lLeft, -halfH, -gap, -halfH + 6 * s),
        cornerR,
      ),
      Paint()..color = lLight.withAlpha((a * 0.7).toInt()),
    );
    // Bottom shadow (3D)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(lLeft, halfH - 6 * s, -gap, halfH),
        cornerR,
      ),
      Paint()..color = lDark.withAlpha(a),
    );

    // --- RIGHT PANEL ---
    final rightRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(gap, -halfH, lRight, halfH),
      cornerR,
    );
    canvas.drawRRect(rightRect, Paint()..color = rColor.withAlpha(a));
    // Top highlight
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(gap, -halfH, lRight, -halfH + 6 * s),
        cornerR,
      ),
      Paint()..color = rLight.withAlpha((a * 0.7).toInt()),
    );
    // Bottom shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(gap, halfH - 6 * s, lRight, halfH),
        cornerR,
      ),
      Paint()..color = rDark.withAlpha(a),
    );

    // Shimmer streak
    final shimmerX = sin(_shimmer) * (lRight - lLeft) * 0.3;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(shimmerX, 0), width: 20 * s, height: gateH * 0.6),
        Radius.circular(10 * s),
      ),
      Paint()..color = Color.fromARGB((a * 0.12).toInt(), 255, 255, 255),
    );

    // --- LABELS ---
    final fontSize = (22 * s).clamp(9.0, 26.0);
    final tp = TextPaint(
      style: TextStyle(
        color: Color.fromARGB(a, 255, 255, 255),
        fontSize: fontSize,
        fontWeight: FontWeight.w900,
        letterSpacing: 1,
      ),
    );

    final leftCx = (lLeft + (-gap)) / 2;
    tp.render(canvas, leftOption.label, Vector2(leftCx, 0), anchor: Anchor.center);

    final rightCx = (gap + lRight) / 2;
    tp.render(canvas, rightOption.label, Vector2(rightCx, 0), anchor: Anchor.center);
  }
}
