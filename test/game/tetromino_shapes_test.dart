import 'package:flutter_test/flutter_test.dart';
import 'package:tetris_game/game/board_cell.dart';
import 'package:tetris_game/game/tetromino_shapes.dart';
import 'package:tetris_game/values.dart';

void main() {
  const int cellsPerPiece = 4;

  test('every tetromino has a shape', () {
    expect(spawnShapes.keys.toSet(), Tetromino.values.toSet());
  });

  for (final Tetromino type in Tetromino.values) {
    test('$type has 4 distinct cells normalized to (0, 0)', () {
      final List<BoardCell> cells = spawnShapes[type]!;

      expect(cells.toSet().length, cellsPerPiece);
      expect(cells.map((BoardCell c) => c.row).reduce(_min), 0);
      expect(cells.map((BoardCell c) => c.col).reduce(_min), 0);
    });
  }
}

int _min(int a, int b) => a < b ? a : b;
