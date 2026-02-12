import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game/crowd_runner_game.dart';
import 'overlays/game_over_overlay.dart';
import 'overlays/hud_overlay.dart';
import 'overlays/main_menu_overlay.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const CrowdRunnerApp());
}

class CrowdRunnerApp extends StatelessWidget {
  const CrowdRunnerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final game = CrowdRunnerGame();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Crowd Runner',
      theme: ThemeData.dark(),
      home: Scaffold(
        body: GameWidget<CrowdRunnerGame>(
          game: game,
          overlayBuilderMap: {
            'MainMenu': (context, game) => MainMenuOverlay(game: game),
            'Hud': (context, game) => HudOverlay(game: game),
            'GameOver': (context, game) => GameOverOverlay(game: game),
          },
          initialActiveOverlays: const ['MainMenu'],
        ),
      ),
    );
  }
}
