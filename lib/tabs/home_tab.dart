// tabs/home_tab.dart
import 'package:flutter/material.dart';
import '../utils/preferences.dart';
import '../widgets/game_board.dart';

class HomeTab extends StatelessWidget {
  final void Function(ThemeMode) themeSetter;
  final int boardSize;
  final bool soundOn;

  const HomeTab({
    super.key,
    required this.themeSetter,
    required this.boardSize,
    required this.soundOn,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('2048')),
      body: Center(
        child: GameBoard(
        ),
      ),
    );
  }
}
