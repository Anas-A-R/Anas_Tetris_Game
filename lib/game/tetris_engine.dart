import 'dart:math';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:tetris_game/game/board_cell.dart';
import 'package:tetris_game/game/tetromino_shapes.dart';
import 'package:tetris_game/values.dart';

enum StepOutcome { moved, locked, gameOver }

const int _minBoardSize = 4;
const int _startingLevel = 1;
const int _linesPerLevel = 10;
const int _hardDropPointsPerRow = 2;

/// Base points for clearing 0..4 lines at once (before the level multiplier).
const List<int> _lineClearScores = [0, 100, 300, 500, 800];

const Duration _baseTickInterval = Duration(milliseconds: 800);
const Duration _tickSpeedupPerLevel = Duration(milliseconds: 70);
const Duration _minTickInterval = Duration(milliseconds: 100);

/// Column shifts tried (in order) when a rotation collides.
const List<int> _kickColumnShifts = [1, -1, 2, -2];

/// Pure Dart falling-blocks rules engine. No timers, no UI.
///
/// Spawn convention: a new piece is centered horizontally and placed so the
/// bottom row of its spawn shape sits on board row 0. Two-row shapes therefore
/// occupy rows -1 and 0, the I piece occupies row 0 only. Cells above the
/// board (negative rows) never collide with anything but the side walls.
class TetrisEngine {
  TetrisEngine({this.rows = 15, this.columns = 10, Random? random})
    : _random = random ?? Random() {
    if (rows < _minBoardSize) {
      throw ArgumentError.value(rows, 'rows', 'must be >= $_minBoardSize');
    }
    if (columns < _minBoardSize) {
      throw ArgumentError.value(
        columns,
        'columns',
        'must be >= $_minBoardSize',
      );
    }
    reset();
  }

  final int rows;
  final int columns;
  final Random _random;

  late List<List<Tetromino?>> _board;
  final List<Tetromino> _bag = [];

  late Tetromino _type;
  late List<BoardCell> _local; // piece cells relative to its bounding box
  late int _boxSize;
  late int _originRow;
  late int _originCol;
  late Tetromino _next;
  Tetromino? _held;

  int _score = 0;
  int _linesCleared = 0;
  bool _isGameOver = false;
  List<int> _lastClearedRows = const <int>[];

  Tetromino? cellAt(int row, int col) {
    _checkBounds(row, col);
    return _board[row][col];
  }

  Tetromino get currentType => _type;
  List<BoardCell> get activeCells => _place(_local, _originRow, _originCol);
  List<BoardCell> get ghostCells {
    final int distance = _dropDistance();
    return [for (final BoardCell c in activeCells) c.translate(distance, 0)];
  }

  Tetromino get nextType => _next;
  Tetromino? get heldType => _held;
  int get score => _score;
  int get level => _startingLevel + _linesCleared ~/ _linesPerLevel;
  int get linesCleared => _linesCleared;
  bool get isGameOver => _isGameOver;
  List<int> get lastClearedRows => _lastClearedRows;

  Duration get tickInterval {
    final Duration speed =
        _baseTickInterval - _tickSpeedupPerLevel * (level - _startingLevel);
    return speed < _minTickInterval ? _minTickInterval : speed;
  }

  bool moveLeft() => !_isGameOver && _tryMove(0, -1);

  bool moveRight() => !_isGameOver && _tryMove(0, 1);

  /// Rotates clockwise, trying simple wall kicks. O never rotates.
  bool rotate() {
    if (_isGameOver || _type == Tetromino.O) return false;
    final List<BoardCell> rotated = [
      for (final BoardCell c in _local) BoardCell(c.col, _boxSize - 1 - c.row),
    ];
    final List<BoardCell> kicks = [
      const BoardCell(0, 0),
      for (final int shift in _kickColumnShifts) BoardCell(0, shift),
      if (_type == Tetromino.I) const BoardCell(-1, 0),
    ];
    for (final BoardCell kick in kicks) {
      final int row = _originRow + kick.row;
      final int col = _originCol + kick.col;
      if (_fits(_place(rotated, row, col))) {
        _local = rotated;
        _originRow = row;
        _originCol = col;
        return true;
      }
    }
    return false;
  }

  /// Gravity step: moves down one row, or locks, clears lines and spawns.
  StepOutcome tick() {
    if (_isGameOver) return StepOutcome.gameOver;
    _lastClearedRows = const <int>[];
    if (_tryMove(1, 0)) return StepOutcome.moved;
    return _lock();
  }

  StepOutcome hardDrop() {
    if (_isGameOver) return StepOutcome.gameOver;
    _lastClearedRows = const <int>[];
    final int distance = _dropDistance();
    _originRow += distance;
    _score += distance * _hardDropPointsPerRow;
    return _lock();
  }

  /// Swaps the current piece with the held one (or the next piece if nothing
  /// is held yet). Can be used any number of times, so pressing it again
  /// brings the previous piece back.
  ///
  /// The incoming piece takes the falling piece's place (same bottom row and
  /// left column) instead of restarting from the top. If it does not fit there
  /// even after small nudges, the swap is refused and nothing changes.
  bool hold() {
    if (_isGameOver) return false;
    final Tetromino outgoing = _type;
    if (!_placeInPlaceOfCurrent(_held ?? _next)) return false;
    if (_held == null) _next = _drawFromBag();
    _held = outgoing;
    return true;
  }

  void reset() {
    _board = List.generate(rows, (_) => _emptyRow());
    _bag.clear();
    _held = null;
    _score = 0;
    _linesCleared = 0;
    _isGameOver = false;
    _lastClearedRows = const <int>[];
    _next = _drawFromBag();
    _spawnNext();
  }

  @visibleForTesting
  void setCellForTest(int row, int col, Tetromino? type) {
    _checkBounds(row, col);
    _board[row][col] = type;
  }

  // --- internals ---

  List<Tetromino?> _emptyRow() => List<Tetromino?>.filled(columns, null);

  void _checkBounds(int row, int col) {
    if (row < 0 || row >= rows) {
      throw RangeError.range(row, 0, rows - 1, 'row');
    }
    if (col < 0 || col >= columns) {
      throw RangeError.range(col, 0, columns - 1, 'col');
    }
  }

  List<BoardCell> _place(List<BoardCell> local, int row, int col) => [
    for (final BoardCell c in local) c.translate(row, col),
  ];

  bool _isFree(BoardCell c) {
    if (c.col < 0 || c.col >= columns || c.row >= rows) return false;
    return c.row < 0 || _board[c.row][c.col] == null;
  }

  bool _fits(List<BoardCell> cells) => cells.every(_isFree);

  bool _tryMove(int dRow, int dCol) {
    final List<BoardCell> moved = [
      for (final BoardCell c in activeCells) c.translate(dRow, dCol),
    ];
    if (!_fits(moved)) return false;
    _originRow += dRow;
    _originCol += dCol;
    return true;
  }

  int _dropDistance() {
    final List<BoardCell> cells = activeCells;
    int distance = 0;
    while (_fits([
      for (final BoardCell c in cells) c.translate(distance + 1, 0),
    ])) {
      distance++;
    }
    return distance;
  }

  Tetromino _drawFromBag() {
    if (_bag.isEmpty) {
      _bag
        ..addAll(Tetromino.values)
        ..shuffle(_random);
    }
    return _bag.removeLast();
  }

  /// Spawns [type] in its spawn orientation. Returns false if it overlaps
  /// landed blocks.
  bool _spawn(Tetromino type) {
    final BoardCell extent = _shapeExtent(type);
    _type = type;
    _local = spawnShapes[type]!;
    _boxSize = max(extent.row, extent.col) + 1;
    _originRow = -extent.row; // bottom row of the shape lands on row 0
    _originCol = (columns - _boxSize) ~/ 2;
    return _fits(activeCells);
  }

  /// Largest row and column used by [type]'s spawn shape.
  BoardCell _shapeExtent(Tetromino type) {
    int maxRow = 0;
    int maxCol = 0;
    for (final BoardCell c in spawnShapes[type]!) {
      maxRow = max(maxRow, c.row);
      maxCol = max(maxCol, c.col);
    }
    return BoardCell(maxRow, maxCol);
  }

  /// Puts [type] (spawn orientation) where the falling piece is: same bottom
  /// row and left column, nudged like a rotation kick if blocked. Returns
  /// false and changes nothing when there is no room.
  bool _placeInPlaceOfCurrent(Tetromino type) {
    final List<BoardCell> current = activeCells;
    final int bottom = current.map((BoardCell c) => c.row).reduce(max);
    final int left = current.map((BoardCell c) => c.col).reduce(min);
    final BoardCell extent = _shapeExtent(type);
    final List<BoardCell> shape = spawnShapes[type]!;
    final int baseRow = bottom - extent.row;
    final int baseCol = min(left, columns - 1 - extent.col);
    final List<BoardCell> nudges = [
      const BoardCell(0, 0),
      for (final int shift in _kickColumnShifts) BoardCell(0, shift),
      const BoardCell(-1, 0),
    ];
    for (final BoardCell nudge in nudges) {
      final int row = baseRow + nudge.row;
      final int col = baseCol + nudge.col;
      if (!_fits(_place(shape, row, col))) continue;
      _type = type;
      _local = shape;
      _boxSize = max(extent.row, extent.col) + 1;
      _originRow = row;
      _originCol = col;
      return true;
    }
    return false;
  }

  bool _spawnNext() {
    final Tetromino type = _next;
    _next = _drawFromBag();
    return _spawn(type);
  }

  StepOutcome _lock() {
    final List<BoardCell> cells = activeCells;
    if (cells.any((BoardCell c) => c.row < 0)) {
      _isGameOver = true;
      return StepOutcome.gameOver;
    }
    for (final BoardCell c in cells) {
      _board[c.row][c.col] = _type;
    }
    _clearFullRows();
    if (!_spawnNext()) {
      _isGameOver = true;
      return StepOutcome.gameOver;
    }
    return StepOutcome.locked;
  }

  /// Removes every full row, shifting the rows above down.
  void _clearFullRows() {
    final List<int> cleared = [
      for (int r = 0; r < rows; r++)
        if (_board[r].every((Tetromino? cell) => cell != null)) r,
    ];
    if (cleared.isEmpty) return;
    final int scoreIndex = min(cleared.length, _lineClearScores.length - 1);
    _score += _lineClearScores[scoreIndex] * level;
    _linesCleared += cleared.length;
    _lastClearedRows = List.unmodifiable(cleared);
    _board = [
      for (int i = 0; i < cleared.length; i++) _emptyRow(),
      for (int r = 0; r < rows; r++)
        if (!cleared.contains(r)) _board[r],
    ];
  }
}
