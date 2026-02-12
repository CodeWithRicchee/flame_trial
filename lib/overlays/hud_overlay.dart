import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../game/crowd_runner_game.dart';

class HudOverlay extends StatefulWidget {
  final Game game;
  const HudOverlay({super.key, required this.game});

  @override
  State<HudOverlay> createState() => _HudOverlayState();
}

class _HudOverlayState extends State<HudOverlay> {
  CrowdRunnerGame get _game => widget.game as CrowdRunnerGame;

  @override
  void initState() {
    super.initState();
    Future.doWhile(() async {
      await Future.delayed(const Duration(milliseconds: 60));
      if (!mounted) return false;
      setState(() {});
      return _game.state == PlayState.playing;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          children: [
            // Top row: Score, Coins, Crowd count
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Score
                _chip(
                  icon: Icons.star_rounded,
                  iconColor: const Color(0xFFFFB300),
                  text: '${_game.score}',
                  bgColor: Colors.white.withValues(alpha: 0.9),
                  textColor: const Color(0xFF333333),
                ),
                // Coins
                _chip(
                  icon: Icons.monetization_on_rounded,
                  iconColor: const Color(0xFFFFD700),
                  text: '${_game.coins}',
                  bgColor: const Color(0xFFFFF8E1).withValues(alpha: 0.95),
                  textColor: const Color(0xFFE6A800),
                ),
                // Crowd count
                _chip(
                  icon: Icons.groups_rounded,
                  iconColor: Colors.white,
                  text: '${_game.playerCrowd.count}',
                  bgColor: const Color(0xFF2196F3),
                  textColor: Colors.white,
                ),
              ],
            ),

            // Power-up indicators
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_game.hasShield)
                  _powerUpBadge(
                    Icons.shield_rounded,
                    'SHIELD',
                    const Color(0xFF00E676),
                    _game.shieldTimer,
                  ),
                if (_game.hasShield && _game.hasMagnet)
                  const SizedBox(width: 8),
                if (_game.hasMagnet)
                  _powerUpBadge(
                    Icons.attractions_rounded,
                    'MAGNET',
                    const Color(0xFFFF1744),
                    _game.magnetTimer,
                  ),
              ],
            ),

            // Combo indicator
            if (_game.combo > 1)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF6F00).withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'COMBO x${_game.combo}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _chip({
    required IconData icon,
    required Color iconColor,
    required String text,
    required Color bgColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: textColor,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _powerUpBadge(
      IconData icon, String label, Color color, double timer) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 4),
          Text(
            '${timer.ceil()}s',
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
