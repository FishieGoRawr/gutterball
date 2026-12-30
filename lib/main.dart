import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import 'game/gutterball_game.dart';
import 'src/palette.dart';

void main() {
  runApp(const GutterballApp());
}

class GutterballApp extends StatelessWidget {
  const GutterballApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gutterball',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Palette.bg,
      ),
      home: const GamePage(),
    );
  }
}

class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  late final GutterballGame _game = GutterballGame();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Palette.bg,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          return Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => _game.pointerToLane(e.localPosition, size),
            onPointerMove: (e) => _game.pointerToLane(e.localPosition, size),
            child: GameWidget<GutterballGame>(game: _game),
          );
        },
      ),
    );
  }
}
