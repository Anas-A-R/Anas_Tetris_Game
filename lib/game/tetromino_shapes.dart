import 'package:tetris_game/game/board_cell.dart';
import 'package:tetris_game/values.dart';

/// Spawn orientation of each tetromino, normalized so the top-left of its
/// bounding box is (0, 0). Used for spawning and for preview boxes.
const Map<Tetromino, List<BoardCell>> spawnShapes = {
  Tetromino.I: [
    BoardCell(0, 0),
    BoardCell(0, 1),
    BoardCell(0, 2),
    BoardCell(0, 3),
  ],
  Tetromino.O: [
    BoardCell(0, 0),
    BoardCell(0, 1),
    BoardCell(1, 0),
    BoardCell(1, 1),
  ],
  Tetromino.T: [
    BoardCell(0, 1),
    BoardCell(1, 0),
    BoardCell(1, 1),
    BoardCell(1, 2),
  ],
  Tetromino.L: [
    BoardCell(0, 2),
    BoardCell(1, 0),
    BoardCell(1, 1),
    BoardCell(1, 2),
  ],
  Tetromino.J: [
    BoardCell(0, 0),
    BoardCell(1, 0),
    BoardCell(1, 1),
    BoardCell(1, 2),
  ],
  Tetromino.S: [
    BoardCell(0, 1),
    BoardCell(0, 2),
    BoardCell(1, 0),
    BoardCell(1, 1),
  ],
  Tetromino.Z: [
    BoardCell(0, 0),
    BoardCell(0, 1),
    BoardCell(1, 1),
    BoardCell(1, 2),
  ],
};
