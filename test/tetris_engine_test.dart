import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tetris_game/game/board_cell.dart';
import 'package:tetris_game/game/tetris_engine.dart';
import 'package:tetris_game/values.dart';

const int _defaultRows = 15;
const int _defaultColumns = 10;
const int _maxSeedSearch = 500;
const int _verticalIColumn = 6; // I spawns at cols 3..6, rotates into col 6
const int _verticalIRows = 4;
const int _hardDropPointsPerRow = 2;
const Map<int, int> _baseScores = {1: 100, 2: 300, 3: 500, 4: 800};

TetrisEngine _engineWithCurrent(
  Tetromino type, {
  int rows = _defaultRows,
  int columns = _defaultColumns,
}) {
  for (int seed = 0; seed < _maxSeedSearch; seed++) {
    final TetrisEngine engine = TetrisEngine(
      rows: rows,
      columns: columns,
      random: Random(seed),
    );
    if (engine.currentType == type) return engine;
  }
  throw StateError('No seed produced $type as the first piece');
}

void _clearBoard(TetrisEngine engine) {
  for (int r = 0; r < engine.rows; r++) {
    for (int c = 0; c < engine.columns; c++) {
      engine.setCellForTest(r, c, null);
    }
  }
}

void _fillRow(TetrisEngine engine, int row, {Set<int> gaps = const {}}) {
  for (int c = 0; c < engine.columns; c++) {
    if (!gaps.contains(c)) engine.setCellForTest(row, c, Tetromino.T);
  }
}

int _dropDistance(TetrisEngine engine) =>
    engine.ghostCells.first.row - engine.activeCells.first.row;

/// Hard-drops pieces (wiping the board) until the current piece is I.
void _waitForI(TetrisEngine engine) {
  while (engine.currentType != Tetromino.I) {
    engine.hardDrop();
    _clearBoard(engine);
  }
}

/// Drops a vertical I into a one-wide well that completes [lines] rows.
/// Returns the number of rows the piece dropped.
int _clearLinesWithVerticalI(TetrisEngine engine, int lines) {
  _waitForI(engine);
  _clearBoard(engine);
  for (int r = engine.rows - lines; r < engine.rows; r++) {
    _fillRow(engine, r, gaps: {_verticalIColumn});
  }
  expect(engine.rotate(), isTrue);
  final int dropped = _dropDistance(engine);
  expect(engine.hardDrop(), StepOutcome.locked);
  return dropped;
}

int _minCol(List<BoardCell> cells) => cells.map((c) => c.col).reduce(min);
int _maxCol(List<BoardCell> cells) => cells.map((c) => c.col).reduce(max);

void main() {
  group('construction', () {
    test('rejects boards smaller than 4x4', () {
      expect(() => TetrisEngine(rows: 3), throwsArgumentError);
      expect(() => TetrisEngine(columns: 3), throwsArgumentError);
    });

    test('starts fresh', () {
      final TetrisEngine engine = TetrisEngine(random: Random(42));
      expect(engine.score, 0);
      expect(engine.level, 1);
      expect(engine.linesCleared, 0);
      expect(engine.isGameOver, isFalse);
      expect(engine.heldType, isNull);
      expect(engine.lastClearedRows, isEmpty);
      expect(engine.tickInterval, const Duration(milliseconds: 800));
    });

    test('cellAt throws RangeError out of bounds', () {
      final TetrisEngine engine = TetrisEngine(random: Random(42));
      expect(() => engine.cellAt(-1, 0), throwsRangeError);
      expect(() => engine.cellAt(_defaultRows, 0), throwsRangeError);
      expect(() => engine.cellAt(0, _defaultColumns), throwsRangeError);
      expect(engine.cellAt(0, 0), isNull);
    });

    test('spawns centered with bottom of shape on row 0', () {
      final TetrisEngine engine = _engineWithCurrent(Tetromino.T);
      final List<BoardCell> cells = engine.activeCells;
      expect(cells.map((c) => c.row).reduce(max), 0);
      expect(cells.map((c) => c.row).reduce(min), -1);
      expect(_minCol(cells), 3);
      expect(_maxCol(cells), 5);
    });
  });

  group('movement', () {
    test('left is blocked by the wall', () {
      final TetrisEngine engine = TetrisEngine(random: Random(42));
      while (engine.moveLeft()) {}
      expect(_minCol(engine.activeCells), 0);
      expect(engine.moveLeft(), isFalse);
    });

    test('right is blocked by the wall', () {
      final TetrisEngine engine = TetrisEngine(random: Random(42));
      while (engine.moveRight()) {}
      expect(_maxCol(engine.activeCells), _defaultColumns - 1);
      expect(engine.moveRight(), isFalse);
    });

    test('tick moves the piece down one row', () {
      final TetrisEngine engine = TetrisEngine(random: Random(42));
      final List<BoardCell> before = engine.activeCells;
      expect(engine.tick(), StepOutcome.moved);
      expect(engine.activeCells, [for (final c in before) c.translate(1, 0)]);
    });

    test('tick locks at the bottom and spawns the next piece', () {
      final TetrisEngine engine = TetrisEngine(random: Random(42));
      final Tetromino type = engine.currentType;
      final Tetromino next = engine.nextType;
      StepOutcome outcome = StepOutcome.moved;
      while (outcome == StepOutcome.moved) {
        outcome = engine.tick();
      }
      expect(outcome, StepOutcome.locked);
      expect(engine.cellAt(_defaultRows - 1, _defaultColumns ~/ 2), isNotNull);
      expect(engine.currentType, next);
      expect(
        List.generate(
          _defaultColumns,
          (c) => engine.cellAt(_defaultRows - 1, c),
        ).where((t) => t == type).length,
        greaterThan(0),
      );
    });
  });

  group('rotation', () {
    test('O never rotates', () {
      final TetrisEngine engine = _engineWithCurrent(Tetromino.O);
      final List<BoardCell> before = engine.activeCells;
      expect(engine.rotate(), isFalse);
      expect(engine.activeCells, before);
    });

    test('rotates clockwise and returns to the start after four turns', () {
      final TetrisEngine engine = _engineWithCurrent(Tetromino.T);
      final List<BoardCell> start = engine.activeCells;
      engine.tick();
      engine.tick();
      for (int i = 0; i < 4; i++) {
        expect(engine.rotate(), isTrue);
      }
      final List<BoardCell> end = engine.activeCells;
      expect(end.toSet(), {for (final c in start) c.translate(2, 0)});
    });

    test('is rejected when every kick collides', () {
      final TetrisEngine engine = _engineWithCurrent(Tetromino.T);
      engine.tick();
      engine.tick(); // cells now on rows 1..2
      _fillRow(engine, 3, gaps: {0, 1, 7, 8, 9});
      final List<BoardCell> before = engine.activeCells;
      expect(engine.rotate(), isFalse);
      expect(engine.activeCells, before);
    });

    test('wall kick shifts the piece back inside the board', () {
      final TetrisEngine engine = _engineWithCurrent(Tetromino.T);
      for (int i = 0; i < 3; i++) {
        expect(engine.rotate(), isTrue);
      }
      while (engine.moveRight()) {}
      expect(_maxCol(engine.activeCells), _defaultColumns - 1);
      expect(engine.rotate(), isTrue);
      final List<BoardCell> cells = engine.activeCells;
      expect(_maxCol(cells), lessThan(_defaultColumns));
      expect(_maxCol(cells) - _minCol(cells), 2); // horizontal again
    });

    test('works from any orientation for the I piece', () {
      final TetrisEngine engine = _engineWithCurrent(Tetromino.I);
      expect(engine.rotate(), isTrue);
      expect(engine.activeCells.map((c) => c.col).toSet().length, 1);
      expect(engine.rotate(), isTrue);
      expect(engine.activeCells.map((c) => c.row).toSet().length, 1);
    });
  });

  group('ghost and hard drop', () {
    test('ghost is the active piece dropped straight down', () {
      final TetrisEngine engine = TetrisEngine(random: Random(42));
      final List<BoardCell> active = engine.activeCells;
      final int distance =
          _defaultRows - 1 - active.map((c) => c.row).reduce(max);
      expect(engine.ghostCells, [
        for (final c in active) c.translate(distance, 0),
      ]);
    });

    test('ghost rests on landed blocks', () {
      final TetrisEngine engine = _engineWithCurrent(Tetromino.O);
      engine.setCellForTest(_defaultRows - 1, 4, Tetromino.T);
      expect(engine.ghostCells.map((c) => c.row).reduce(max), _defaultRows - 2);
    });

    test('hard drop awards 2 points per row and locks on the ghost', () {
      final TetrisEngine engine = TetrisEngine(random: Random(42));
      final Tetromino type = engine.currentType;
      final Tetromino next = engine.nextType;
      final int distance = _dropDistance(engine);
      final List<BoardCell> ghost = engine.ghostCells;
      expect(engine.hardDrop(), StepOutcome.locked);
      expect(engine.score, distance * _hardDropPointsPerRow);
      for (final BoardCell c in ghost) {
        expect(engine.cellAt(c.row, c.col), type);
      }
      expect(engine.currentType, next);
    });
  });

  group('line clears', () {
    test('single line', () {
      final TetrisEngine engine = _engineWithCurrent(Tetromino.I);
      _fillRow(engine, _defaultRows - 1, gaps: {3, 4, 5, 6});
      final int dropped = _dropDistance(engine);
      expect(engine.hardDrop(), StepOutcome.locked);
      expect(engine.linesCleared, 1);
      expect(engine.lastClearedRows, [_defaultRows - 1]);
      expect(engine.score, 100 + dropped * _hardDropPointsPerRow);
      for (int c = 0; c < _defaultColumns; c++) {
        expect(engine.cellAt(_defaultRows - 1, c), isNull);
      }
    });

    test('two adjacent lines shift the rows above down', () {
      final TetrisEngine engine = _engineWithCurrent(Tetromino.I);
      _fillRow(engine, 14, gaps: {_verticalIColumn});
      _fillRow(engine, 13, gaps: {_verticalIColumn});
      engine.setCellForTest(12, 0, Tetromino.J);
      engine.rotate();
      engine.hardDrop();
      expect(engine.linesCleared, 2);
      expect(engine.lastClearedRows, [13, 14]);
      expect(engine.cellAt(14, 0), Tetromino.J);
      expect(engine.cellAt(14, _verticalIColumn), Tetromino.I);
      expect(engine.cellAt(13, _verticalIColumn), Tetromino.I);
      expect(engine.cellAt(14, 1), isNull);
      expect(engine.cellAt(12, 0), isNull);
    });

    test('two non-adjacent lines', () {
      final TetrisEngine engine = _engineWithCurrent(Tetromino.I);
      _fillRow(engine, 14, gaps: {_verticalIColumn});
      engine.setCellForTest(13, 0, Tetromino.J);
      _fillRow(engine, 12, gaps: {_verticalIColumn});
      engine.setCellForTest(11, 1, Tetromino.L);
      engine.rotate();
      engine.hardDrop();
      expect(engine.linesCleared, 2);
      expect(engine.lastClearedRows, [12, 14]);
      expect(engine.cellAt(14, 0), Tetromino.J);
      expect(engine.cellAt(13, 1), Tetromino.L);
      expect(engine.cellAt(14, _verticalIColumn), Tetromino.I);
      expect(engine.cellAt(13, _verticalIColumn), Tetromino.I);
      expect(engine.cellAt(12, _verticalIColumn), isNull);
    });

    test('a row that becomes full after the shift is cleared too', () {
      // Rows 13 and 14 are both full once the I lands; row 12 holds the
      // remainder of the I and must not be mistaken for a full row.
      final TetrisEngine engine = _engineWithCurrent(Tetromino.I);
      _fillRow(engine, 14, gaps: {_verticalIColumn});
      _fillRow(engine, 13, gaps: {_verticalIColumn});
      _fillRow(engine, 12, gaps: {_verticalIColumn});
      engine.rotate();
      engine.hardDrop();
      expect(engine.linesCleared, 3);
      expect(engine.lastClearedRows, [12, 13, 14]);
      expect(engine.cellAt(14, _verticalIColumn), Tetromino.I);
      expect(engine.cellAt(14, 0), isNull);
    });

    test('lastClearedRows is empty after a lock that clears nothing', () {
      final TetrisEngine engine = TetrisEngine(random: Random(42));
      engine.hardDrop();
      expect(engine.lastClearedRows, isEmpty);
    });
  });

  group('scoring and levels', () {
    for (final MapEntry<int, int> entry in _baseScores.entries) {
      test('${entry.key} line(s) score ${entry.value} at level 1', () {
        final TetrisEngine engine = _engineWithCurrent(Tetromino.I);
        final int dropped = _clearLinesWithVerticalI(engine, entry.key);
        expect(engine.linesCleared, entry.key);
        expect(engine.score, entry.value + dropped * _hardDropPointsPerRow);
      });
    }

    test('level goes up at 10 lines and score is multiplied by level', () {
      final TetrisEngine engine = _engineWithCurrent(Tetromino.I);
      _clearLinesWithVerticalI(engine, _verticalIRows);
      _clearLinesWithVerticalI(engine, _verticalIRows);
      expect(engine.linesCleared, 8);
      expect(engine.level, 1);
      _clearLinesWithVerticalI(engine, _verticalIRows);
      expect(engine.linesCleared, 12);
      expect(engine.level, 2);
      expect(engine.tickInterval, const Duration(milliseconds: 730));

      _waitForI(engine);
      _clearBoard(engine);
      final int before = engine.score;
      final int dropped = _clearLinesWithVerticalI(engine, 1);
      expect(
        engine.score - before,
        _baseScores[1]! * 2 + dropped * _hardDropPointsPerRow,
      );
    });

    test('tick interval never drops below 100ms', () {
      final TetrisEngine engine = _engineWithCurrent(Tetromino.I);
      Duration previous = engine.tickInterval;
      while (engine.level < 12) {
        _clearLinesWithVerticalI(engine, _verticalIRows);
        expect(engine.tickInterval <= previous, isTrue);
        previous = engine.tickInterval;
      }
      expect(engine.tickInterval, const Duration(milliseconds: 100));
    });
  });

  group('hold', () {
    test('first hold stores the current piece and brings in the next', () {
      final TetrisEngine engine = TetrisEngine(random: Random(42));
      final Tetromino first = engine.currentType;
      final Tetromino next = engine.nextType;
      expect(engine.hold(), isTrue);
      expect(engine.heldType, first);
      expect(engine.currentType, next);
    });

    test('every press swaps back and forth without a limit', () {
      final TetrisEngine engine = TetrisEngine(random: Random(42));
      final Tetromino first = engine.currentType;
      engine.hold();
      final Tetromino second = engine.currentType;
      final Tetromino upcoming = engine.nextType;

      for (int press = 0; press < 5; press++) {
        expect(engine.hold(), isTrue);
        final bool backToFirst = press.isEven;
        expect(engine.currentType, backToFirst ? first : second);
        expect(engine.heldType, backToFirst ? second : first);
      }
      // Swapping never consumes the next piece.
      expect(engine.nextType, upcoming);
    });

    test('swaps with the held piece after the next lock', () {
      final TetrisEngine engine = _engineWithCurrent(Tetromino.T);
      engine.hold();
      engine.hardDrop();
      final Tetromino current = engine.currentType;
      expect(engine.hold(), isTrue);
      expect(engine.currentType, Tetromino.T);
      expect(engine.heldType, current);
    });

    test('swapped-in piece keeps the falling position, not the top', () {
      final TetrisEngine engine = TetrisEngine(random: Random(42));
      for (int i = 0; i < 6; i++) {
        engine.tick();
      }
      engine.moveLeft();
      final int bottomBefore = _bottomRow(engine.activeCells);
      final int leftBefore = _leftCol(engine.activeCells);

      for (int press = 0; press < 4; press++) {
        expect(engine.hold(), isTrue);
        expect(_bottomRow(engine.activeCells), bottomBefore);
        expect(_leftCol(engine.activeCells), leftBefore);
      }
    });

    test('swap does not change the fall speed', () {
      final TetrisEngine engine = TetrisEngine(random: Random(42));
      final Duration before = engine.tickInterval;

      engine.hold();
      engine.hold();

      expect(engine.tickInterval, before);
    });

    test('swap near the right wall shifts the piece inside the board', () {
      final TetrisEngine engine = _engineWithCurrent(Tetromino.O);
      while (engine.moveRight()) {}
      for (int i = 0; i < 4; i++) {
        engine.tick();
      }

      expect(engine.hold(), isTrue);

      for (final BoardCell c in engine.activeCells) {
        expect(c.col, inInclusiveRange(0, engine.columns - 1));
      }
    });

    test('swap is refused and nothing changes when there is no room', () {
      final TetrisEngine engine = _engineWithCurrent(Tetromino.O);
      for (int i = 0; i < 6; i++) {
        engine.tick();
      }
      // Wall in the O: fill every cell around it except its own.
      final Set<BoardCell> own = engine.activeCells.toSet();
      for (int row = 0; row < engine.rows; row++) {
        for (int col = 0; col < engine.columns; col++) {
          if (!own.contains(BoardCell(row, col))) {
            engine.setCellForTest(row, col, Tetromino.Z);
          }
        }
      }
      final Tetromino next = engine.nextType;
      final List<BoardCell> cells = engine.activeCells;

      expect(engine.hold(), isFalse);
      expect(engine.currentType, Tetromino.O);
      expect(engine.heldType, isNull);
      expect(engine.nextType, next);
      expect(engine.activeCells, cells);
      expect(engine.isGameOver, isFalse);
    });
  });

  group('7-bag', () {
    test('every type appears once per 7 pieces', () {
      final TetrisEngine engine = TetrisEngine(rows: 100, random: Random(42));
      final List<Tetromino> dealt = [];
      for (int i = 0; i < Tetromino.values.length * 3; i++) {
        dealt.add(engine.currentType);
        expect(engine.hardDrop(), StepOutcome.locked);
      }
      for (int i = 0; i < dealt.length; i += Tetromino.values.length) {
        final Set<Tetromino> bag =
            dealt.sublist(i, i + Tetromino.values.length).toSet();
        expect(bag.length, Tetromino.values.length);
      }
    });
  });

  group('game over', () {
    TetrisEngine blockedSpawnEngine() {
      final TetrisEngine engine = _engineWithCurrent(Tetromino.I);
      for (int r = 1; r < _defaultRows; r++) {
        _fillRow(engine, r, gaps: {0});
      }
      return engine;
    }

    test('a blocked spawn ends the game', () {
      final TetrisEngine engine = blockedSpawnEngine();
      expect(engine.tick(), StepOutcome.gameOver);
      expect(engine.isGameOver, isTrue);
    });

    test('locking above the board ends the game', () {
      final TetrisEngine engine = TetrisEngine(random: Random(42));
      for (int r = 1; r < _defaultRows; r++) {
        _fillRow(engine, r, gaps: {0});
      }
      expect(engine.hardDrop(), StepOutcome.gameOver);
      expect(engine.isGameOver, isTrue);
    });

    test('mutating methods are no-ops afterwards', () {
      final TetrisEngine engine = blockedSpawnEngine();
      engine.tick();
      final int score = engine.score;
      final List<BoardCell> cells = engine.activeCells;
      expect(engine.moveLeft(), isFalse);
      expect(engine.moveRight(), isFalse);
      expect(engine.rotate(), isFalse);
      expect(engine.hold(), isFalse);
      expect(engine.tick(), StepOutcome.gameOver);
      expect(engine.hardDrop(), StepOutcome.gameOver);
      expect(engine.score, score);
      expect(engine.activeCells, cells);
    });
  });

  group('reset', () {
    test('restores a fresh game with the same dimensions', () {
      final TetrisEngine engine = _engineWithCurrent(Tetromino.I);
      engine.hold();
      engine.hardDrop();
      _clearLinesWithVerticalI(engine, 1);
      engine.reset();
      expect(engine.score, 0);
      expect(engine.level, 1);
      expect(engine.linesCleared, 0);
      expect(engine.isGameOver, isFalse);
      expect(engine.heldType, isNull);
      expect(engine.lastClearedRows, isEmpty);
      expect(engine.rows, _defaultRows);
      expect(engine.columns, _defaultColumns);
      for (int r = 0; r < _defaultRows; r++) {
        for (int c = 0; c < _defaultColumns; c++) {
          expect(engine.cellAt(r, c), isNull);
        }
      }
    });
  });
}

int _bottomRow(List<BoardCell> cells) =>
    cells.map((BoardCell c) => c.row).reduce(max);

int _leftCol(List<BoardCell> cells) =>
    cells.map((BoardCell c) => c.col).reduce(min);
