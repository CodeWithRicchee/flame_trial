import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../game/crowd_runner_game.dart';

class GameOverOverlay extends StatefulWidget {
  final Game game;
  const GameOverOverlay({super.key, required this.game});

  @override
  State<GameOverOverlay> createState() => _GameOverOverlayState();
}

class _GameOverOverlayState extends State<GameOverOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  CrowdRunnerGame get _game => widget.game as CrowdRunnerGame;

  // Ad simulation state
  bool _watchingAd = false;
  int _adCountdown = 3;
  Timer? _adTimer;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _adTimer?.cancel();
    super.dispose();
  }

  void _startWatchingAd() {
    setState(() {
      _watchingAd = true;
      _adCountdown = 3;
    });

    _adTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _adCountdown--;
      });
      if (_adCountdown <= 0) {
        timer.cancel();
        _game.continueGame();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final earnedCoins = (_game.score / 100).floor();
    final canContinue = !_game.continueUsed;

    return FadeTransition(
      opacity: CurvedAnimation(parent: _ctrl, curve: Curves.easeOut),
      child: Container(
        color: Colors.black54,
        child: SafeArea(
          child: Center(
            child: _watchingAd ? _buildAdScreen() : _buildGameOverScreen(earnedCoins, canContinue),
          ),
        ),
      ),
    );
  }

  Widget _buildAdScreen() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 280,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              const Icon(Icons.play_circle_filled_rounded,
                  color: Color(0xFFE53935), size: 64),
              const SizedBox(height: 16),
              const Text(
                'WATCHING AD...',
                style: TextStyle(
                  color: Color(0xFF333333),
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 24),
              // Countdown circle
              SizedBox(
                width: 80,
                height: 80,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 80,
                      height: 80,
                      child: CircularProgressIndicator(
                        value: (3 - _adCountdown) / 3,
                        strokeWidth: 6,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: const AlwaysStoppedAnimation(Color(0xFF4CAF50)),
                      ),
                    ),
                    Text(
                      '$_adCountdown',
                      style: const TextStyle(
                        color: Color(0xFF333333),
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Revive in $_adCountdown...',
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGameOverScreen(int earnedCoins, bool canContinue) {
    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'DEFEATED!',
            style: TextStyle(
              color: Color(0xFFE53935),
              fontSize: 48,
              fontWeight: FontWeight.w900,
              letterSpacing: 4,
            ),
          ),
          const SizedBox(height: 24),

          // Score card
          Container(
            width: 220,
            padding: const EdgeInsets.symmetric(vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                const Icon(Icons.emoji_events_rounded,
                    color: Color(0xFFFFB300), size: 42),
                const SizedBox(height: 6),
                Text(
                  'SCORE',
                  style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 12,
                      letterSpacing: 3),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_game.score}',
                  style: const TextStyle(
                    color: Color(0xFF1565C0),
                    fontSize: 44,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (_game.highScore > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    'BEST: ${_game.highScore}',
                    style: TextStyle(
                      color: Colors.grey.shade400,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                // Coins earned
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8E1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.monetization_on_rounded,
                          color: Color(0xFFFFB300), size: 20),
                      const SizedBox(width: 6),
                      Text(
                        '+$earnedCoins',
                        style: const TextStyle(
                          color: Color(0xFFE6A800),
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Watch Ad to Continue
          if (canContinue) ...[
            GestureDetector(
              onTap: _startWatchingAd,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF6F00), Color(0xFFFFAB00)],
                  ),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF6F00).withValues(alpha: 0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.play_circle_outline_rounded,
                        color: Colors.white, size: 26),
                    SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'WATCH AD',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                          ),
                        ),
                        Text(
                          'Continue playing!',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Retry
          GestureDetector(
            onTap: () => _game.startGame(),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color:
                        const Color(0xFF4CAF50).withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.replay_rounded,
                      color: Colors.white, size: 24),
                  SizedBox(width: 8),
                  Text(
                    'RETRY',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 3,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () {
              _game.state = PlayState.menu;
              _game.overlays.remove('GameOver');
              _game.overlays.add('MainMenu');
            },
            child: Text(
              'MAIN MENU',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 13,
                letterSpacing: 2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
