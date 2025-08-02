// main.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:two_zero_four_eight/utils/preferences.dart';
import 'package:two_zero_four_eight/tabs/history_tab.dart';
import 'package:two_zero_four_eight/tabs/settings_tab.dart';
import 'dart:math';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Preferences.init();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = Preferences.isDarkMode ? ThemeMode.dark : ThemeMode.light;

  void _updateTheme(ThemeMode mode) {
    setState(() {
      _themeMode = mode;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '2048 Game',
      themeMode: _themeMode,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      home: MainGameScreen(onThemeChanged: _updateTheme),
      debugShowCheckedModeBanner: false,
    );
  }
}

class MainGameScreen extends StatefulWidget {
  final void Function(ThemeMode) onThemeChanged;
  const MainGameScreen({super.key, required this.onThemeChanged});

  @override
  State<MainGameScreen> createState() => _MainGameScreenState();
}

class _MainGameScreenState extends State<MainGameScreen> {
  int score = 0;
  bool gameOver = false;
  bool won = false;
  List<List<int>> board = [];
  final AudioPlayer player = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _initBoard();
  }

  void _initBoard() {
    final size = Preferences.boardSize;
    board = List.generate(size, (_) => List.filled(size, 0));
    score = 0;
    gameOver = false;
    won = false;
    _addRandomTile();
    _addRandomTile();
    setState(() {});
  }

  void _addRandomTile() {
    final rand = Random();
    final empty = <Point<int>>[];

    for (int i = 0; i < board.length; i++) {
      for (int j = 0; j < board[i].length; j++) {
        if (board[i][j] == 0) empty.add(Point(i, j));
      }
    }
    if (empty.isNotEmpty) {
      final p = empty[rand.nextInt(empty.length)];
      board[p.x][p.y] = rand.nextDouble() < 0.9 ? 2 : 4;
    }
  }

  void _playSound(String type) async {
    if (!Preferences.soundOn) return;
    await player.play(AssetSource('$type.wav'));
  }

  void _onSwipe(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final dx = details.velocity.pixelsPerSecond.dx;
    final dy = details.velocity.pixelsPerSecond.dy;

    if (dx.abs() > dy.abs()) {
      if (dx > 0) _move("right");
      else _move("left");
    } else {
      if (dy > 0) _move("down");
      else _move("up");
    }
  }

  void _move(String direction) {
    final old = board.map((row) => [...row]).toList();
    _moveBoard(direction);
    if (!_boardsEqual(old, board)) {
      _addRandomTile();
      _playSound("merge");
      if (_checkWin()) {
        won = true;
        _playSound("win");
        Preferences.addScore(score);
      }
      if (!_canMove()) {
        gameOver = true;
        _playSound("gameover");
        Preferences.addScore(score);
      }
      setState(() {});
    }
  }

  bool _boardsEqual(List<List<int>> a, List<List<int>> b) {
    for (int i = 0; i < a.length; i++) {
      for (int j = 0; j < a.length; j++) {
        if (a[i][j] != b[i][j]) return false;
      }
    }
    return true;
  }

  bool _canMove() {
    for (int i = 0; i < board.length; i++) {
      for (int j = 0; j < board[i].length; j++) {
        final val = board[i][j];
        if (val == 0) return true;
        if (i < board.length - 1 && board[i + 1][j] == val) return true;
        if (j < board.length - 1 && board[i][j + 1] == val) return true;
      }
    }
    return false;
  }

  bool _checkWin() {
    return board.any((row) => row.any((val) => val == 2048));
  }

  void _moveBoard(String dir) {
    for (int i = 0; i < board.length; i++) {
      List<int> row = dir == 'left' || dir == 'right'
          ? board[i]
          : [for (int j = 0; j < board.length; j++) board[j][i]];

      if (dir == 'right' || dir == 'down') {
        row = row.reversed.toList();
      }

      List<int> compressed = row.where((val) => val != 0).toList();
      for (int j = 0; j < compressed.length - 1; j++) {
        if (compressed[j] == compressed[j + 1]) {
          compressed[j] *= 2;
          score += compressed[j];
          compressed[j + 1] = 0;
        }
      }
      compressed = compressed.where((val) => val != 0).toList();
      compressed += List.filled(board.length - compressed.length, 0);

      if (dir == 'right' || dir == 'down') {
        compressed = compressed.reversed.toList();
      }

      for (int j = 0; j < board.length; j++) {
        if (dir == 'left' || dir == 'right') {
          board[i][j] = compressed[j];
        } else {
          board[j][i] = compressed[j];
        }
      }
    }
  }

  Widget _buildBoard() {
    return GestureDetector(
      onHorizontalDragEnd: _onSwipe,
      onVerticalDragEnd: _onSwipe,
      child: Column(
        children: [
          for (var row in board)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var val in row)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.all(4),
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: val == 0 ? Colors.grey[300] : Colors.orange[100 + (val.bitLength * 10)],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      val == 0 ? '' : '$val',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('2048'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.grid_on)),
              Tab(icon: Icon(Icons.history)),
              Tab(icon: Icon(Icons.settings)),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Score: $score'),
                      ElevatedButton(onPressed: _initBoard, child: const Text('Restart')),
                    ],
                  ),
                ),
                if (won)
                  const Text("🎉 You reached 2048! 🎉", style: TextStyle(fontSize: 20, color: Colors.green)),
                if (gameOver)
                  const Text("💀 Game Over", style: TextStyle(fontSize: 20, color: Colors.red)),
                Expanded(child: Center(child: _buildBoard())),
              ],
            ),
            const HistoryTab(),
            SettingsTab(themeSetter: widget.onThemeChanged),
          ],
        ),
      ),
    );
  }
}