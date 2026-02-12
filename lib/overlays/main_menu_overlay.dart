import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../game/crowd_runner_game.dart';

class MainMenuOverlay extends StatefulWidget {
  final Game game;
  const MainMenuOverlay({super.key, required this.game});

  @override
  State<MainMenuOverlay> createState() => _MainMenuOverlayState();
}

class _MainMenuOverlayState extends State<MainMenuOverlay> {
  CrowdRunnerGame get _game => widget.game as CrowdRunnerGame;
  bool _showShop = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF87CEEB), Color(0xFFE0F0FF)],
        ),
      ),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: _showShop ? _buildShop() : _buildMainMenu(),
          ),
        ),
      ),
    );
  }

  Widget _buildMainMenu() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Title
        const Text(
          'CROWD',
          style: TextStyle(
            fontSize: 56,
            fontWeight: FontWeight.w900,
            color: Color(0xFF1565C0),
            height: 1.0,
            letterSpacing: 6,
          ),
        ),
        const Text(
          'RUNNER',
          style: TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.w900,
            color: Color(0xFFE53935),
            height: 1.1,
            letterSpacing: 10,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Build your army. Crush the enemies!',
          style: TextStyle(color: Color(0xFF666666), fontSize: 14),
        ),

        // Coin balance
        if (_game.coins > 0) ...[
          const SizedBox(height: 16),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.monetization_on_rounded,
                    color: Color(0xFFFFB300), size: 22),
                const SizedBox(width: 6),
                Text(
                  '${_game.coins}',
                  style: const TextStyle(
                    color: Color(0xFFE6A800),
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 40),

        // Play button
        _PlayButton(onTap: () => _game.startGame()),
        const SizedBox(height: 20),

        // Shop button
        GestureDetector(
          onTap: () => setState(() => _showShop = true),
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 36, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFFF6F00),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFF6F00).withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.shopping_bag_rounded,
                    color: Colors.white, size: 24),
                SizedBox(width: 8),
                Text(
                  'SHOP',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 4,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 32),

        // Instructions
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 32),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Column(
            children: [
              _InfoRow(Icons.swipe, 'Swipe to move your crowd',
                  Color(0xFF1565C0)),
              SizedBox(height: 10),
              _InfoRow(Icons.add_circle, 'Green gates grow your team',
                  Color(0xFF4CAF50)),
              SizedBox(height: 10),
              _InfoRow(Icons.remove_circle, 'Red gates shrink your team',
                  Color(0xFFE53935)),
              SizedBox(height: 10),
              _InfoRow(Icons.groups, 'Clash enemies - numbers win!',
                  Color(0xFFFF9800)),
              SizedBox(height: 10),
              _InfoRow(Icons.warning_rounded, 'Dodge arrows & bombs!',
                  Color(0xFF7B1FA2)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildShop() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Back button
        GestureDetector(
          onTap: () => setState(() => _showShop = false),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.8),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.arrow_back_rounded,
                color: Color(0xFF333333), size: 24),
          ),
        ),
        const SizedBox(height: 16),

        const Text(
          'SHOP',
          style: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w900,
            color: Color(0xFFFF6F00),
            letterSpacing: 6,
          ),
        ),
        const SizedBox(height: 8),

        // Coin balance
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF8E1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.monetization_on_rounded,
                  color: Color(0xFFFFB300), size: 24),
              const SizedBox(width: 6),
              Text(
                '${_game.coins}',
                style: const TextStyle(
                  color: Color(0xFFE6A800),
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Shop items
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              _ShopItem(
                icon: Icons.shield_rounded,
                color: const Color(0xFF00E676),
                title: 'Start Shield',
                desc: '8 seconds of protection',
                cost: 10,
                coins: _game.coins,
                purchased: _game.shopShield,
                onBuy: () {
                  if (_game.coins >= 10) {
                    setState(() {
                      _game.coins -= 10;
                      _game.shopShield = true;
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              _ShopItem(
                icon: Icons.attractions_rounded,
                color: const Color(0xFFFF1744),
                title: 'Start Magnet',
                desc: 'Attract coins for 10s',
                cost: 15,
                coins: _game.coins,
                purchased: _game.shopMagnet,
                onBuy: () {
                  if (_game.coins >= 15) {
                    setState(() {
                      _game.coins -= 15;
                      _game.shopMagnet = true;
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              _ShopItem(
                icon: Icons.group_add_rounded,
                color: const Color(0xFF2196F3),
                title: '+10 Members',
                desc: 'Start with extra crowd',
                cost: 20,
                coins: _game.coins,
                purchased: _game.shopExtraMembers >= 10,
                onBuy: () {
                  if (_game.coins >= 20) {
                    setState(() {
                      _game.coins -= 20;
                      _game.shopExtraMembers += 10;
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              _ShopItem(
                icon: Icons.group_add_rounded,
                color: const Color(0xFF1565C0),
                title: '+25 Members',
                desc: 'Big army start!',
                cost: 40,
                coins: _game.coins,
                purchased: _game.shopExtraMembers >= 25,
                onBuy: () {
                  if (_game.coins >= 40) {
                    setState(() {
                      _game.coins -= 40;
                      _game.shopExtraMembers += 25;
                    });
                  }
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Watch ad for free coins
        GestureDetector(
          onTap: () {
            // Simulate watching an ad for coins
            setState(() {
              _game.coins += 5;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Row(
                  children: [
                    Icon(Icons.monetization_on_rounded,
                        color: Color(0xFFFFD700), size: 20),
                    SizedBox(width: 8),
                    Text('+5 coins!',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
                backgroundColor: const Color(0xFF333333),
                duration: const Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            );
          },
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFF6F00), Color(0xFFFFAB00)],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.play_circle_outline_rounded,
                    color: Colors.white, size: 22),
                SizedBox(width: 8),
                Text(
                  'WATCH AD  +5',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                SizedBox(width: 4),
                Icon(Icons.monetization_on_rounded,
                    color: Color(0xFFFFD700), size: 18),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ShopItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String desc;
  final int cost;
  final int coins;
  final bool purchased;
  final VoidCallback onBuy;

  const _ShopItem({
    required this.icon,
    required this.color,
    required this.title,
    required this.desc,
    required this.cost,
    required this.coins,
    required this.purchased,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    final canAfford = coins >= cost && !purchased;
    return GestureDetector(
      onTap: canAfford ? onBuy : null,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: purchased
              ? Colors.grey.shade200
              : Colors.white.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(18),
          border: canAfford
              ? Border.all(color: color.withValues(alpha: 0.4), width: 2)
              : null,
          boxShadow: [
            if (!purchased)
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: purchased
                    ? Colors.grey.shade300
                    : color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon,
                  color: purchased ? Colors.grey : color, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: purchased
                          ? Colors.grey
                          : const Color(0xFF333333),
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    desc,
                    style: TextStyle(
                        color: Colors.grey.shade500, fontSize: 11),
                  ),
                ],
              ),
            ),
            if (purchased)
              const Icon(Icons.check_circle_rounded,
                  color: Color(0xFF4CAF50), size: 24)
            else
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: canAfford
                      ? color.withValues(alpha: 0.15)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.monetization_on_rounded,
                        color: canAfford
                            ? const Color(0xFFFFB300)
                            : Colors.grey,
                        size: 16),
                    const SizedBox(width: 4),
                    Text(
                      '$cost',
                      style: TextStyle(
                        color: canAfford
                            ? const Color(0xFFE6A800)
                            : Colors.grey,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PlayButton extends StatefulWidget {
  final VoidCallback onTap;
  const _PlayButton({required this.onTap});

  @override
  State<_PlayButton> createState() => _PlayButtonState();
}

class _PlayButtonState extends State<_PlayButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween(begin: 1.0, end: 1.08).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
      ),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 52, vertical: 18),
          decoration: BoxDecoration(
            color: const Color(0xFF2196F3),
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2196F3).withValues(alpha: 0.4),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.play_arrow_rounded,
                  color: Colors.white, size: 32),
              SizedBox(width: 8),
              Text(
                'PLAY',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  const _InfoRow(this.icon, this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text,
              style:
                  TextStyle(color: Colors.grey.shade700, fontSize: 13)),
        ),
      ],
    );
  }
}
