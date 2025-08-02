// widgets/game_board.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import '../utils/preferences.dart';

class GameBoard extends StatefulWidget {
  const GameBoard({super.key});

  @override
  State<GameBoard> createState() => _GameBoardState();
}

class _GameBoardState extends State<GameBoard> with TickerProviderStateMixin {
  late int boardSize;
  late List<List<int>> board;
  late AudioPlayer audioPlayer;
  bool gameWon = false;

  @override
  void initState() {
    super.initState();
    boardSize = Preferences.boardSize;
    board = List.generate(boardSize, (_) => List.filled(boardSize, 0));
    audioPlayer = AudioPlayer();
    _addTile();
    _addTile();
  }

  void _addTile() {
    final empty = <Point<int>>[];
    for (int r = 0; r < boardSize; r++) {
      for (int c = 0; c < boardSize; c++) {
        if (board[r][c] == 0) empty.add(Point(r, c));
      }
    }
    if (empty.isNotEmpty) {
      final p = empty[Random().nextInt(empty.length)];
      board[p.x][p.y] = Random().nextInt(10) == 0 ? 4 : 2;
    }
  }

  void _playSound(String asset) async {
    if (Preferences.soundOn) {
      await audioPlayer.play(AssetSource(asset));
    }
  }

  bool _moveLeft() {
    bool moved = false;
    for (int r = 0; r < boardSize; r++) {
      List<int> row = board[r].where((v) => v != 0).toList();
      for (int i = 0; i < row.length - 1; i++) {
        if (row[i] == row[i + 1]) {
          row[i] *= 2;
          row[i + 1] = 0;
          if (row[i] == 2048 && !gameWon) {
            _showWinDialog();
            gameWon = true;
          }
          _playSound('merge.mp3');
        }
      }
      row = row.where((v) => v != 0).toList();
      while (row.length < boardSize) {
        row.add(0);
      }
      if (!ListEquality().equals(row, board[r])) {
        board[r] = row;
        moved = true;
      }
    }
    return moved;
  }

  void _onSwipe(DragEndDetails details, DragUpdateDetails update) {
    final dx = update.delta.dx;
    final dy = update.delta.dy;
    final isHorizontal = dx.abs() > dy.abs();
    bool moved = false;

    setState(() {
      if (isHorizontal) {
        if (dx > 0) moved = _moveRight();
        else moved = _moveLeft();
      } else {
        if (dy > 0) moved = _moveDown();
        else moved = _moveUp();
      }

      if (moved) _addTile();
    });
  }

  bool _moveRight() {
    board = board.map((row) => row.reversed.toList()).toList();
    final moved = _moveLeft();
    board = board.map((row) => row.reversed.toList()).toList();
    return moved;
  }

  bool _moveUp() {
    board = _transpose(board);
    final moved = _moveLeft();
    board = _transpose(board);
    return moved;
  }

  bool _moveDown() {
    board = _transpose(board);
    final moved = _moveRight();
    board = _transpose(board);
    return moved;
  }

  List<List<int>> _transpose(List<List<int>> matrix) {
    return List.generate(boardSize,
            (i) => List.generate(boardSize, (j) => matrix[j][i]));
  }

  void _showWinDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('You Win! 🎉'),
        content: const Text('You reached 2048!'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    _playSound('win.mp3');
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanUpdate: (d) => _onSwipe(DragEndDetails(), d),
      child: Scaffold(
        appBar: AppBar(title: const Text('2048')),
        body: Center(
          child: AspectRatio(
            aspectRatio: 1,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade800,
                borderRadius: BorderRadius.circular(12),
              ),
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                itemCount: boardSize * boardSize,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: boardSize,
                  crossAxisSpacing: 5,
                  mainAxisSpacing: 5,
                ),
                itemBuilder: (_, index) {
                  final r = index ~/ boardSize;
                  final c = index % boardSize;
                  final val = board[r][c];
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      color: val == 0 ? Colors.grey : Colors.orangeAccent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        val == 0 ? '' : '$val',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: val < 8 ? Colors.black : Colors.white,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ListEquality {
  bool equals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}