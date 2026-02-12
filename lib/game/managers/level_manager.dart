import 'dart:math';

import 'package:flame/components.dart';

import '../crowd_runner_game.dart';
import '../components/collectible.dart';
import '../components/enemy_wave.dart';
import '../components/gate.dart';

/// Difficulty phases:
/// Phase 1 (0-12s):  Only good gates + coins. No enemies. Build up your army.
/// Phase 2 (12-25s): Mixed gates + normal enemies (1-3). Easy clashes.
/// Phase 3 (25-45s): Normal gates + archers + moderate enemies. Coins + gems.
/// Phase 4 (45-70s): Bombers + shielded + obstacles. Shield & magnet power-ups.
/// Phase 5 (70s+):   Boss waves, giants, golden gates, full difficulty.

class LevelManager extends Component with HasGameReference<CrowdRunnerGame> {
  final Random _rng = Random();
  double _gateTimer = 0;
  double _enemyTimer = 0;
  double _coinTimer = 0;
  double _powerUpTimer = 0;
  double _obstacleTimer = 0;
  double _bossTimer = 0;
  double _trailTimer = 0;
  double _totalTime = 0;

  final List<Component> _spawned = [];
  final List<Gate> _activeGates = [];
  final List<Collectible> _activeCollectibles = [];

  void reset() {
    _gateTimer = 1.5;
    _enemyTimer = 0;
    _coinTimer = 0;
    _powerUpTimer = 0;
    _obstacleTimer = 0;
    _bossTimer = 0;
    _totalTime = 0;
    clearAll();
  }

  void clearAll() {
    for (final s in _spawned) {
      s.removeFromParent();
    }
    _spawned.clear();
    _activeGates.clear();
    _activeCollectibles.clear();
  }

  int get phase {
    if (_totalTime < 12) return 1;
    if (_totalTime < 25) return 2;
    if (_totalTime < 45) return 3;
    if (_totalTime < 70) return 4;
    return 5;
  }

  double get _gateInterval {
    switch (phase) {
      case 1:
        return 2.8;
      case 2:
        return 2.4;
      case 3:
        return 2.0;
      case 4:
        return 1.6;
      default:
        return 1.3;
    }
  }

  double get _enemyInterval {
    switch (phase) {
      case 1:
        return 999; // no enemies
      case 2:
        return 5.0;
      case 3:
        return 3.5;
      case 4:
        return 2.5;
      default:
        return 1.8;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (game.state != PlayState.playing) return;

    _totalTime += dt;
    _spawned.removeWhere((s) => s.isRemoved);
    _activeGates.removeWhere((g) => g.isRemoved);
    _activeCollectibles.removeWhere((c) => c.isRemoved);

    _checkGateCollisions();
    _checkCollectibleCollisions();

    // --- GATES ---
    _gateTimer += dt;
    if (_gateTimer >= _gateInterval) {
      _gateTimer = 0;
      _spawnGate();
    }

    // --- ENEMIES ---
    _enemyTimer += dt;
    if (_enemyTimer >= _enemyInterval) {
      _enemyTimer = 0;
      _spawnEnemy();
    }

    // --- COINS (from phase 1) ---
    _coinTimer += dt;
    if (_coinTimer >= 0.8) {
      _coinTimer = 0;
      _spawnCoin();
    }

    // --- OBSTACLES (from phase 3) ---
    if (phase >= 3) {
      _obstacleTimer += dt;
      if (_obstacleTimer >= 6.0) {
        _obstacleTimer = 0;
        _spawnObstacle();
      }
    }

    // --- POWER-UPS (from phase 2) ---
    if (phase >= 2) {
      _powerUpTimer += dt;
      final interval = phase >= 4 ? 10.0 : 14.0;
      if (_powerUpTimer >= interval) {
        _powerUpTimer = 0;
        _spawnPowerUp();
      }
    }

    // --- BOSS WAVES (from phase 4) ---
    if (phase >= 4) {
      _bossTimer += dt;
      if (_bossTimer >= 22.0) {
        _bossTimer = 0;
        _spawnBossWave();
      }
    }

    // Trail + dust
    _trailTimer += dt;
    if (_trailTimer > 0.05) {
      _trailTimer = 0;
      game.particles.trailAt(
        Vector2(game.playerCrowd.centerX, game.playerY + 10),
      );
      game.particles.dustAt(
        Vector2(game.playerCrowd.centerX, game.playerY + 15),
      );
    }
  }

  void _checkGateCollisions() {
    final crowdX = game.playerCrowd.centerX;
    final crowdY = game.playerY;

    for (final gate in _activeGates) {
      if (gate.isRemoved) continue;
      if ((gate.position.y - crowdY).abs() < 30) {
        gate.collect(crowdX);
      }
    }
  }

  void _checkCollectibleCollisions() {
    final crowdX = game.playerCrowd.centerX;
    final crowdY = game.playerY;
    final crowdR = game.playerCrowd.formationRadius;

    for (final item in _activeCollectibles) {
      if (item.isRemoved) continue;
      final dx = item.position.x - crowdX;
      final dy = item.position.y - crowdY;
      final dist = dx * dx + dy * dy;
      final hitR =
          item.type == CollectibleType.obstacle ? 35.0 : crowdR + 15;
      if (dist < hitR * hitR) {
        item.collect();
      }
    }
  }

  void _spawnGate() {
    // Phase 1: both sides are good
    if (phase == 1) {
      final g1 = GateOption(
        isMultiplier: _rng.nextBool(),
        value: _rng.nextBool() ? _rng.nextInt(2) + 2 : _rng.nextInt(8) + 3,
      );
      final g2 = GateOption(
        isMultiplier: _rng.nextBool(),
        value: _rng.nextBool() ? _rng.nextInt(2) + 2 : _rng.nextInt(6) + 2,
      );
      final gate = Gate(leftOption: g1, rightOption: g2);
      gate.position = Vector2(game.bridgeCenterX, game.vanishY - 5);
      _spawned.add(gate);
      _activeGates.add(gate);
      game.add(gate);
      return;
    }

    // Phase 5: 10% golden gate chance
    if (phase >= 5 && _rng.nextDouble() < 0.10) {
      final golden = Gate(
        leftOption: GateOption(isMultiplier: true, value: 5),
        rightOption:
            GateOption(isMultiplier: false, value: _rng.nextInt(10) + 5),
      );
      golden.position = Vector2(game.bridgeCenterX, game.vanishY - 5);
      _spawned.add(golden);
      _activeGates.add(golden);
      game.add(golden);
      return;
    }

    // Normal gate
    final gate = Gate.random(_rng);
    gate.position = Vector2(game.bridgeCenterX, game.vanishY - 5);
    _spawned.add(gate);
    _activeGates.add(gate);
    game.add(gate);
  }

  void _spawnEnemy() {
    final playerCount = game.playerCrowd.count;

    // Pick enemy type based on phase
    EnemyType enemyType = EnemyType.normal;
    if (phase >= 3) {
      final roll = _rng.nextDouble();
      if (phase >= 5) {
        if (roll < 0.05) {
          enemyType = EnemyType.giant;
        } else if (roll < 0.20) {
          enemyType = EnemyType.archer;
        } else if (roll < 0.35) {
          enemyType = EnemyType.bomber;
        } else if (roll < 0.50) {
          enemyType = EnemyType.shielded;
        }
      } else if (phase >= 4) {
        if (roll < 0.20) {
          enemyType = EnemyType.archer;
        } else if (roll < 0.35) {
          enemyType = EnemyType.bomber;
        } else if (roll < 0.45) {
          enemyType = EnemyType.shielded;
        }
      } else {
        // Phase 3
        if (roll < 0.20) {
          enemyType = EnemyType.archer;
        }
      }
    }

    // Scale enemy count by phase
    int enemyCount;
    if (enemyType == EnemyType.giant) {
      enemyCount = _rng.nextInt(3) + 2; // 2-4 (displayed as multiplied)
    } else {
      switch (phase) {
        case 2:
          enemyCount = _rng.nextInt(2) + 1;
        case 3:
          final mn = max(1, (playerCount * 0.2).floor());
          final mx = max(2, (playerCount * 0.5).floor());
          enemyCount = _rng.nextInt(mx - mn + 1) + mn;
        case 4:
          final mn = max(2, (playerCount * 0.3).floor());
          final mx = max(3, (playerCount * 0.7).floor());
          enemyCount = _rng.nextInt(mx - mn + 1) + mn;
        default:
          final mn = max(3, (playerCount * 0.4).floor());
          final mx = max(5, (playerCount * 0.85).floor());
          enemyCount = _rng.nextInt(mx - mn + 1) + mn;
      }
    }

    final enemy = EnemyWave(count: enemyCount, type: enemyType);
    enemy.position = Vector2(game.bridgeCenterX, game.vanishY - 10);
    _spawned.add(enemy);
    game.add(enemy);
  }

  void _spawnCoin() {
    final coin = Collectible(
      type: CollectibleType.coin,
      roadFraction: 0.2 + _rng.nextDouble() * 0.6,
    );
    coin.position = Vector2(game.bridgeCenterX, game.vanishY - 5);
    _spawned.add(coin);
    _activeCollectibles.add(coin);
    game.add(coin);

    // Gem chance increases with phase
    final gemChance = phase >= 3 ? 0.15 : 0.06;
    if (_rng.nextDouble() < gemChance) {
      final gem = Collectible(
        type: CollectibleType.gem,
        roadFraction: 0.3 + _rng.nextDouble() * 0.4,
      );
      gem.position = Vector2(game.bridgeCenterX, game.vanishY - 5);
      _spawned.add(gem);
      _activeCollectibles.add(gem);
      game.add(gem);
    }
  }

  void _spawnObstacle() {
    final obstacle = Collectible(
      type: CollectibleType.obstacle,
      roadFraction: 0.5,
    );
    obstacle.position = Vector2(game.bridgeCenterX, game.vanishY - 5);
    _spawned.add(obstacle);
    _activeCollectibles.add(obstacle);
    game.add(obstacle);
  }

  void _spawnPowerUp() {
    // Randomly pick between shield, magnet
    CollectibleType powerType;
    if (phase >= 3 && _rng.nextDouble() < 0.4) {
      powerType = CollectibleType.magnet;
    } else {
      powerType = CollectibleType.shield;
    }

    final powerUp = Collectible(
      type: powerType,
      roadFraction: 0.3 + _rng.nextDouble() * 0.4,
    );
    powerUp.position = Vector2(game.bridgeCenterX, game.vanishY - 5);
    _spawned.add(powerUp);
    _activeCollectibles.add(powerUp);
    game.add(powerUp);
  }

  void _spawnBossWave() {
    final playerCount = game.playerCrowd.count;

    // Boss wave: mix of types
    final bossCount = max(8, (playerCount * 0.9).floor());
    final bossType = _rng.nextDouble() < 0.3 ? EnemyType.giant : EnemyType.shielded;

    final boss = EnemyWave(
      count: bossType == EnemyType.giant ? _rng.nextInt(3) + 3 : bossCount,
      type: bossType,
    );
    boss.position = Vector2(game.bridgeCenterX, game.vanishY - 15);
    _spawned.add(boss);
    game.add(boss);
  }
}
