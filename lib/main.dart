// main.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:confetti/confetti.dart';
import 'tabs/settings_tab.dart';
import 'tabs/history_tab.dart';
import 'utils/preferences.dart';
import 'widgets/game_board.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isMacOS) {
    // Disable swipe back gesture on macOS
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: []);
  }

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

  void _setThemeMode(ThemeMode mode) {
    setState(() => _themeMode = mode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '2048',
      themeMode: _themeMode,
      theme: ThemeData.light(useMaterial3: true),
      darkTheme: ThemeData.dark(useMaterial3: true),
      home: MainTabs(themeSetter: _setThemeMode),
    );
  }
}

class MainTabs extends StatefulWidget {
  final void Function(ThemeMode) themeSetter;
  const MainTabs({super.key, required this.themeSetter});

  @override
  State<MainTabs> createState() => _MainTabsState();
}

class _MainTabsState extends State<MainTabs> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late int boardSize;
  late bool soundOn;
  int currentScore = 0;
  int maxScore = Preferences.maxScore;
  int moveCount = Preferences.moveCount;
  int maxTile = Preferences.maxTile;
  int currentTabIndex = 0;
  late Widget gameBoard;
  final GlobalKey scoreShakeKey = GlobalKey();
  final GlobalKey explosionKey = GlobalKey();
  final ConfettiController _confettiController = ConfettiController(duration: const Duration(seconds: 1));

  final List<Tab> _tabs = const [
    Tab(text: 'Game'),
    Tab(text: 'History'),
    Tab(text: 'Settings'),
  ];

  @override
  void initState() {
    super.initState();
    boardSize = Preferences.boardSize;
    soundOn = Preferences.soundOn;
    gameBoard = GameBoard(
      key: ValueKey(boardSize),
      size: boardSize,
      soundOn: soundOn,
      onScoreChanged: _updateScore,
    );
    _tabController = TabController(length: _tabs.length, vsync: this);

    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          currentTabIndex = _tabController.index;
        });
        if (_tabController.index == 0) {
          _reloadBoardIfNeeded();
        }
      }
    });
  }

  void _updateScore(int score, {int? moves, int? topTile}) {
    bool scoreIncreased = score > currentScore;
    bool isNewHighScore = score > maxScore;
    bool isNewTopTile = topTile != null && topTile > maxTile;

    if (scoreIncreased) {
      _triggerScoreShake();
    }
    if (isNewHighScore || isNewTopTile) {
      _triggerCelebration();
    }

    setState(() {
      currentScore = score;
      if (isNewHighScore) {
        maxScore = score;
        Preferences.maxScore = score;
      }
      if (moves != null) {
        moveCount = moves;
        Preferences.moveCount = moves;
      }
      if (topTile != null && topTile > maxTile) {
        maxTile = topTile;
        Preferences.maxTile = topTile;
      }
    });
  }

  void _triggerScoreShake() {
    final state = scoreShakeKey.currentState as _ShakeWidgetState?;
    state?.shake();
  }

  void _triggerCelebration() {
    _confettiController.play();
  }

  void _reloadBoardIfNeeded() {
    final newBoardSize = Preferences.boardSize;
    final newSoundOn = Preferences.soundOn;

    if (newBoardSize != boardSize || newSoundOn != soundOn) {
      setState(() {
        boardSize = newBoardSize;
        soundOn = newSoundOn;
        gameBoard = GameBoard(
          key: ValueKey(newBoardSize),
          size: newBoardSize,
          soundOn: newSoundOn,
          onScoreChanged: _updateScore,
        );
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('2048'),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ShakeWidget(
                  key: scoreShakeKey,
                  child: Row(children: [
                    const Icon(Icons.monetization_on, size: 18),
                    const SizedBox(width: 4),
                    Text('Score: $currentScore', key: explosionKey, style: Theme.of(context).textTheme.titleMedium),
                  ]),
                ),
                Text('Max: $maxScore', style: Theme.of(context).textTheme.titleMedium),
                Text('Moves: $moveCount', style: Theme.of(context).textTheme.titleMedium),
                Text('Top Tile: $maxTile', style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: _tabs,
          isScrollable: false,
        ),
      ),
      body: Stack(
        children: [
          IndexedStack(
            index: currentTabIndex,
            children: [
              gameBoard,
              const HistoryTab(),
              SettingsTab(themeSetter: widget.themeSetter),
            ],
          ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              numberOfParticles: 30,
              maxBlastForce: 20,
              minBlastForce: 8,
              emissionFrequency: 0.1,
              gravity: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class ShakeWidget extends StatefulWidget {
  final Widget child;
  const ShakeWidget({super.key, required this.child});

  @override
  State<ShakeWidget> createState() => _ShakeWidgetState();
}

class _ShakeWidgetState extends State<ShakeWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: const Duration(milliseconds: 300), vsync: this);
    _animation = Tween<double>(begin: 0, end: 8).chain(CurveTween(curve: Curves.elasticIn)).animate(_controller);
  }

  void shake() {
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) => Transform.translate(
        offset: Offset(_animation.value, 0),
        child: widget.child,
      ),
    );
  }
}
