// main.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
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
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  void _updateScore(int score) {
    setState(() {
      currentScore = score;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tabViews = [
      GameBoard(size: boardSize, soundOn: soundOn, onScoreChanged: _updateScore),
      const HistoryTab(),
      SettingsTab(themeSetter: widget.themeSetter),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('2048'),
            Text('Score: $currentScore', style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: _tabs,
          isScrollable: false,
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        physics: const NeverScrollableScrollPhysics(),
        children: tabViews,
      ),
    );
  }
}
