import 'dart:math';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import '../utils/preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum MoveDirection {
  up,
  down,
  left,
  right,
}

class GameBoard extends StatefulWidget {
  final int size;
  final bool soundOn;
  final Function(int) onScoreChanged;

  const GameBoard({
    super.key,
    required this.size,
    required this.soundOn,
    required this.onScoreChanged,
  });

  @override
  State<GameBoard> createState() => GameBoardState();
}

class GameBoardState extends State<GameBoard> with TickerProviderStateMixin, WidgetsBindingObserver {
  late int boardSize;
  late List<List<int>> board;
  late AudioPlayer audioPlayer;
  bool gameWon = false;
  bool gameOver = false;
  int score = 0;
  List<List<int>> previousBoard = [];
  int previousScore = 0;
  late AnimationController _explosionController;
  late Map<String, AnimationController> _tileControllers;

  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    boardSize = widget.size;
    board = List.generate(boardSize, (_) => List.filled(boardSize, 0));
    audioPlayer = AudioPlayer();
    _explosionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _tileControllers = {};
    _addTile();
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
  }


  bool _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return false;

    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowLeft) {
      _swipe(MoveDirection.left);
      return true;
    } else if (key == LogicalKeyboardKey.arrowRight) {
      _swipe(MoveDirection.right);
      return true;
    } else if (key == LogicalKeyboardKey.arrowUp) {
      _swipe(MoveDirection.up);
      return true;
    } else if (key == LogicalKeyboardKey.arrowDown) {
      _swipe(MoveDirection.down);
      return true;
    }

    return false;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _explosionController.dispose();
    for (var controller in _tileControllers.values) {
      controller.dispose();
    }
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _restartGame();
    }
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
      setState(() {
        board[p.x][p.y] = Random().nextInt(10) == 0 ? 4 : 2;
      });
    }
  }

  void resetGame() => _restartGame();

  void undoMove() => _undo();

  void _restartGame() {
    setState(() {
      score = 0;
      board = List.generate(boardSize, (_) => List.filled(boardSize, 0));
      gameOver = false;
      gameWon = false;
      _addTile();
      widget.onScoreChanged(score);
    });
  }

  void _playSound(String asset) async {
    if (widget.soundOn) {
      await audioPlayer.play(AssetSource(asset));
    }
  }

  void _haptic() {
    HapticFeedback.lightImpact();
  }

  void _saveState() {
    previousBoard = board.map((row) => List<int>.from(row)).toList();
    previousScore = score;
  }

  void _undo() {
    if (previousBoard.isEmpty){
      return;
    }
    setState(() {
      board = previousBoard.map((row) => List<int>.from(row)).toList();
      score = previousScore;
      widget.onScoreChanged(score);
    });
  }

  void _onSwipe(DragEndDetails details, DragUpdateDetails update){
    final dx = update.delta.dx;
    final dy = update.delta.dy;
    final isHorizontal = dx.abs() > dy.abs();
    MoveDirection dir;
    if (isHorizontal) {
      dir = dx > 0 ? MoveDirection.right : MoveDirection.left;
    } else {
      dir =  dy > 0 ? MoveDirection.down : MoveDirection.up;
    }
    _swipe(dir);
  }

  Offset? _startSwipeOffset;

  void _onPanStart(DragStartDetails details) {
    _startSwipeOffset = details.globalPosition;
  }

  void _onPanEnd(DragEndDetails details) {
    if (_startSwipeOffset == null) return;

    final endOffset = _startSwipeOffset!;
    final velocity = details.velocity.pixelsPerSecond;

    final dx = velocity.dx;
    final dy = velocity.dy;
    final isHorizontal = dx.abs() > dy.abs();

    MoveDirection dir;
    if (isHorizontal) {
      dir = dx > 0 ? MoveDirection.right : MoveDirection.left;
    } else {
      dir = dy > 0 ? MoveDirection.down : MoveDirection.up;
    }

    _swipe(dir);
    _startSwipeOffset = null;
  }

  void _swipe(MoveDirection dir) {
    _playSound("sounds/move.wav");

    bool merged = false;

    _saveState();
    var tmpBoard = board.map((row) => List<int>.from(row)).toList();
    if (dir == MoveDirection.left){
      merged = mergeLeftMatrix(tmpBoard);
    } else if (dir == MoveDirection.right){
      merged = mergeRightMatrix(tmpBoard);
    } else if(dir == MoveDirection.up){
      merged = mergeUp(tmpBoard);
    } else {
      merged = mergeDown(tmpBoard);
    }

    var won = _checkWin();
    var canMove = _canMove();
    setState(() {
      board = tmpBoard.map((row) => List<int>.from(row)).toList();
      if (won) {
        gameWon = true;
        _playSound("sounds/win.wav");
        Preferences.addScore(score);
        _explosionController.forward(from: 0);
        _showWinDialog();
      }  else if (!canMove) {
        gameOver = true;
        _playSound("sounds/game_over.wav");
        Preferences.addScore(score);
        _showGameOverDialog();
      } else if (merged) {
        _playSound("sounds/merge.wav");
      }
    });
    _addTile();
  }

  // ==== MERGE HELPERS ====

  Map<String, dynamic> mergeLeft(List<int> nums) {
    List<int> newNums = nums.where((n) => n != 0).toList();
    List<int> merged = [];
    int i = 0;
    bool isMerged = false;
    while (i < newNums.length) {
      if (i + 1 < newNums.length && newNums[i] == newNums[i + 1]) {
        merged.add(newNums[i] * 2);
        score += newNums[i];
        widget.onScoreChanged(score);
        i += 2;
        isMerged = true;
      } else {
        merged.add(newNums[i]);
        i += 1;
      }
    }

    while (merged.length < nums.length) {
      merged.add(0);
    }

    return {
      'isMerged': isMerged,
      'data': merged,
    };
  }

  Map<String, dynamic> mergeRight(List<int> nums) {
    List<int> reversed = nums.reversed.toList();
    var result = mergeLeft(reversed);
    result["data"] = result["data"].reversed.toList();
    return result;
  }

// ==== 2D MATRIX MERGE HELPERS ====

  bool mergeLeftMatrix(List<List<int>> board) {
    bool isMerged = false;
    for (int row = 0; row < board.length; row++) {
      var result = mergeLeft(board[row]);
      board[row] = result["data"];
      isMerged = result["isMerged"] || isMerged;
    }
    return isMerged;
  }

  bool mergeRightMatrix(List<List<int>> board) {
    bool isMerged = false;
    for (int row = 0; row < board.length; row++) {
      var result = mergeRight(board[row]);
      board[row] = result["data"];
      isMerged = result["isMerged"] || isMerged;
    }
    return isMerged;
  }

  bool mergeUp(List<List<int>> board) {
    int size = board.length;
    bool isMerged = false;
    for (int col = 0; col < size; col++) {
      List<int> column = [];

      for (int row = 0; row < size; row++) {
        column.add(board[row][col]);
      }

      var result = mergeLeft(column);
      isMerged = result["isMerged"] || isMerged;
      for (int row = 0; row < size; row++) {
        board[row][col] = result["data"][row];
      }
    }
    return isMerged;
  }

  bool mergeDown(List<List<int>> board) {
    int size = board.length;
    bool isMerged = false;
    for (int col = 0; col < size; col++) {
      List<int> column = [];

      for (int row = 0; row < size; row++) {
        column.add(board[row][col]);
      }

      var result = mergeRight(column);
      isMerged = result["isMerged"] || isMerged;
      for (int row = 0; row < size; row++) {
        board[row][col] = result["data"][row];
      }
    }
    return isMerged;
  }



  bool _canMove() {
    for (int i = 0; i < board.length; i++) {
      for (int j = 0; j < board[i].length; j++) {
        final val = board[i][j];
        if (val == 0) return true;
        if (i < board.length - 1 && board[i + 1][j] == val) return true;
        if (j < board[i].length - 1 && board[i][j + 1] == val) return true;
      }
    }
    return false;
  }

  bool _checkWin() {
    return board.any((row) => row.any((val) => val == 2048));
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
  }

  void _showGameOverDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Game over!'),
        content: const Text('No more moves!!'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _restartGame();
            },
            child: const Text('Restart'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
        autofocus: true,
        focusNode: _focusNode,
        child: Column(
      children: [
      Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        ElevatedButton.icon(
          onPressed: undoMove,
          icon: const Icon(Icons.undo),
          label: const Text('Undo'),
        ),
        ElevatedButton.icon(
          onPressed: resetGame,
          icon: const Icon(Icons.refresh),
          label: const Text('Reset'),
        ),
      ],
    ),
    const SizedBox(height: 10),
    Expanded(
    child:GestureDetector(
      //onPanUpdate: (d) => _onSwipe(DragEndDetails(), d),
      onPanStart: _onPanStart,
      onPanEnd: _onPanEnd,
      child: AspectRatio(
        aspectRatio: 1,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceVariant,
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
              final key = '$r-$c';
              _tileControllers[key] ??= AnimationController(
                vsync: this,
                duration: const Duration(milliseconds: 200),
              )..forward();

              return SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.1, 0.1),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: _tileControllers[key]!,
                  curve: Curves.easeOut,
                )),
                child: ScaleTransition(
                  scale: Tween(begin: 0.9, end: 1.0).animate(
                    CurvedAnimation(
                      parent: _tileControllers[key]!,
                      curve: Curves.easeOut,
                    ),
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      color: val == 0 ? Colors.grey : Colors.orangeAccent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 200),
                      opacity: val == 0 ? 0.0 : 1.0,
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
    ]
    )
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
