import 'package:flutter_test/flutter_test.dart';
import 'package:tetris_game/game/board_cell.dart';

void main() {
  test('cells with the same row and col are equal and share a hash', () {
    expect(const BoardCell(2, 3), const BoardCell(2, 3));
    expect(const BoardCell(2, 3).hashCode, const BoardCell(2, 3).hashCode);
    expect(const BoardCell(2, 3), isNot(const BoardCell(3, 2)));
  });

  test('translate returns a shifted cell, including negative rows', () {
    const BoardCell cell = BoardCell(0, 5);

    expect(cell.translate(1, -1), const BoardCell(1, 4));
    expect(cell.translate(-2, 0), const BoardCell(-2, 5));
    expect(cell, const BoardCell(0, 5));
  });
}
