import 'dart:math';
import 'dart:ui';

import 'package:flame/events.dart';
import 'package:flame/game.dart';

import 'components/bridge.dart';
import 'components/collectible.dart';
import 'components/crowd.dart';
import 'components/enemy_wave.dart';
import 'components/gate.dart';
import 'components/particle_system.dart';
import 'managers/level_manager.dart';

enum PlayState { menu, playing, clash, gameOver }

class CrowdRunnerGame extends FlameGame
    with HasCollisionDetection, PanDetector {
  late Crowd playerCrowd;
  late Bridge bridge;
  late LevelManager levelManager;
  late GameParticleSystem particles;

  PlayState state = PlayState.menu;

  int score = 0;
  int coins = 0; // persistent currency
  int highScore = 0;
  double gameSpeed = 220.0;
  double _distance = 0;
  double _panStartX = 0;
  bool _panning = false;

  // Power-up state
  double shieldTimer = 0;
  bool get hasShield => shieldTimer > 0;
  double magnetTimer = 0;
  bool get hasMagnet => magnetTimer > 0;
  int combo = 0;

  // Continue (ad) mechanic
  bool continueUsed = false;
  int continueCount = 0; // max 1 per game

  // Shop bought boosts (apply at game start)
  bool shopShield = false;
  bool shopMagnet = false;
  int shopExtraMembers = 0;

  // Screen shake
  double _shakeAmount = 0;
  double _shakeTime = 0;

  Vector2 get shakeOffset {
    if (_shakeAmount <= 0) return Vector2.zero();
    return Vector2(
      sin(_shakeTime * 45) * _shakeAmount,
      cos(_shakeTime * 38) * _shakeAmount * 0.6,
    );
  }

  void triggerShake(double amount) {
    _shakeAmount = amount;
    _shakeTime = 0;
  }

  double get bridgeCenterX => size.x / 2;
  double get playerY => size.y * 0.75;

  // Perspective road helpers
  double get vanishY => size.y * 0.25;

  double perspT(double y) {
    if (size.y <= 0) return 0.0;
    final vy = vanishY;
    if (y <= vy) return 0.0;
    if (y >= size.y) return 1.0;
    return (y - vy) / (size.y - vy);
  }

  double roadLeftAt(double y) {
    final t = perspT(y);
    final halfW = 40 + (size.x * 0.46 - 40) * t;
    return size.x / 2 - halfW;
  }

  double roadRightAt(double y) {
    final t = perspT(y);
    final halfW = 40 + (size.x * 0.46 - 40) * t;
    return size.x / 2 + halfW;
  }

  double roadWidthAt(double y) => roadRightAt(y) - roadLeftAt(y);

  double scaleAt(double y) {
    final t = perspT(y);
    return (0.2 + 0.8 * sqrt(t)).clamp(0.15, 1.0);
  }

  double get bridgeLeft => roadLeftAt(playerY);
  double get bridgeRight => roadRightAt(playerY);
  double get bridgeWidth => bridgeRight - bridgeLeft;

  static const double baseSpeed = 180.0;
  static const double maxSpeed = 450.0;
  static const double speedIncrease = 3.0;

  final Random rng = Random();

  @override
  Color backgroundColor() => const Color(0xFF87CEEB);

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    bridge = Bridge();
    add(bridge);

    playerCrowd = Crowd(initialCount: 5);
    add(playerCrowd);

    particles = GameParticleSystem();
    add(particles);

    levelManager = LevelManager();
    add(levelManager);
  }

  void startGame() {
    state = PlayState.playing;
    score = 0;
    gameSpeed = baseSpeed;
    _distance = 0;
    continueUsed = false;
    continueCount = 0;

    shieldTimer = shopShield ? 8.0 : 0;
    magnetTimer = shopMagnet ? 10.0 : 0;
    combo = 0;

    final startCount = 10 + shopExtraMembers;
    playerCrowd.reset(startCount);
    levelManager.reset();
    particles.clear();

    // Reset shop boosts (one-time use)
    shopShield = false;
    shopMagnet = false;
    shopExtraMembers = 0;

    overlays.remove('MainMenu');
    overlays.remove('GameOver');
    overlays.add('Hud');
  }

  void continueGame() {
    if (continueUsed) return;
    continueUsed = true;
    continueCount++;

    state = PlayState.playing;
    playerCrowd.reset(5);
    shieldTimer = 4.0; // brief shield after revive

    overlays.remove('GameOver');
    overlays.add('Hud');
  }

  void gameOver() {
    if (state == PlayState.gameOver) return;
    state = PlayState.gameOver;

    // Save high score
    if (score > highScore) highScore = score;

    // Award coins based on score
    final earnedCoins = (score / 100).floor();
    coins += earnedCoins;

    triggerShake(12);
    particles.burstAt(
      Vector2(playerCrowd.centerX, playerY),
      count: 60,
      color: const Color(0xFFFF5252),
    );

    levelManager.clearAll();
    overlays.remove('Hud');
    Future.delayed(const Duration(milliseconds: 600), () {
      overlays.add('GameOver');
    });
  }

  void onGateHit(GateOption option) {
    final oldCount = playerCrowd.count;
    int newCount;

    if (option.isMultiplier) {
      newCount = (oldCount * option.value).clamp(1, 999);
    } else {
      newCount = (oldCount + option.value).clamp(1, 999);
    }

    playerCrowd.setCount(newCount);

    final grew = newCount > oldCount;
    final color = grew ? const Color(0xFF69F0AE) : const Color(0xFFFF5252);
    particles.burstAt(
      Vector2(playerCrowd.centerX, playerY - 20),
      count: grew ? 40 : 15,
      color: color,
    );

    if (grew) {
      triggerShake(3);
      combo++;
    } else {
      combo = 0;
    }
    score += (newCount - oldCount).abs() * 10 * (1 + combo);
  }

  void onEnemyClash(EnemyWave enemy) {
    final playerCount = playerCrowd.count;
    final enemyCount = enemy.count;

    // Giant enemies are worth more
    final effectiveCount =
        enemy.type == EnemyType.giant ? enemyCount * 3 : enemyCount;

    triggerShake(8);
    particles.burstAt(
      Vector2(bridgeCenterX, enemy.position.y),
      count: 50,
      color: const Color(0xFFFFAB40),
    );

    if (hasShield) {
      score += effectiveCount * 20;
      enemy.defeat();
      particles.burstAt(
        Vector2(playerCrowd.centerX, playerY),
        count: 30,
        color: const Color(0xFF00E676),
      );
      return;
    }

    if (playerCount > effectiveCount) {
      playerCrowd.setCount(playerCount - effectiveCount);
      score += effectiveCount * 15;
      enemy.defeat();
    } else if (playerCount == effectiveCount) {
      playerCrowd.setCount(1);
      enemy.defeat();
    } else {
      gameOver();
      enemy.defeat();
    }
  }

  void onCollectibleHit(Collectible item) {
    switch (item.type) {
      case CollectibleType.coin:
        score += 50 * (1 + combo);
        coins += 1;
        particles.burstAt(
          Vector2(item.position.x, item.position.y),
          count: 10,
          color: const Color(0xFFFFD700),
        );
      case CollectibleType.gem:
        score += 200 * (1 + combo);
        coins += 5;
        triggerShake(2);
        particles.burstAt(
          Vector2(item.position.x, item.position.y),
          count: 25,
          color: const Color(0xFF9C27B0),
        );
      case CollectibleType.shield:
        shieldTimer = 6.0;
        triggerShake(3);
        particles.burstAt(
          Vector2(playerCrowd.centerX, playerY),
          count: 30,
          color: const Color(0xFF00E676),
        );
      case CollectibleType.magnet:
        magnetTimer = 8.0;
        triggerShake(3);
        particles.burstAt(
          Vector2(playerCrowd.centerX, playerY),
          count: 25,
          color: const Color(0xFFFF1744),
        );
      case CollectibleType.obstacle:
        if (!hasShield) {
          final newCount = (playerCrowd.count - 3).clamp(1, 999);
          playerCrowd.setCount(newCount);
          triggerShake(6);
          particles.burstAt(
            Vector2(playerCrowd.centerX, playerY),
            count: 20,
            color: const Color(0xFFFF6F00),
          );
          if (newCount <= 0) gameOver();
        } else {
          particles.burstAt(
            Vector2(playerCrowd.centerX, playerY),
            count: 15,
            color: const Color(0xFF00E676),
          );
        }
    }
  }

  @override
  void onPanStart(DragStartInfo info) {
    _panStartX = info.eventPosition.global.x;
    _panning = false;
  }

  @override
  void onPanUpdate(DragUpdateInfo info) {
    if (state != PlayState.playing) return;
    final currentX = info.eventPosition.global.x;
    final dx = currentX - _panStartX;
    if (dx.abs() > 2) {
      _panning = true;
      playerCrowd.moveBy(dx * 0.8);
      _panStartX = currentX;
    }
  }

  @override
  void onPanEnd(DragEndInfo info) {
    if (!_panning && state == PlayState.playing) {
      if (_panStartX < size.x / 2) {
        playerCrowd.moveBy(-30);
      } else {
        playerCrowd.moveBy(30);
      }
    }
  }

  @override
  void update(double dt) {
    super.update(dt);

    // Shake decay
    if (_shakeAmount > 0) {
      _shakeTime += dt;
      _shakeAmount = max(0, _shakeAmount - dt * 25);
    }

    if (state != PlayState.playing) return;

    _distance += gameSpeed * dt;
    score = max(score, (_distance / 30).floor());

    if (shieldTimer > 0) shieldTimer -= dt;
    if (magnetTimer > 0) magnetTimer -= dt;

    if (gameSpeed < maxSpeed) {
      gameSpeed += speedIncrease * dt;
    }
  }
}
