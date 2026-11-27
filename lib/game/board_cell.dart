/// A single (row, column) position on the board. Row 0 is the top row;
/// rows above the visible board are negative.
class BoardCell {
  const BoardCell(this.row, this.col);

  final int row;
  final int col;

  BoardCell translate(int dRow, int dCol) => BoardCell(row + dRow, col + dCol);

  @override
  bool operator ==(Object other) =>
      other is BoardCell && other.row == row && other.col == col;

  @override
  int get hashCode => Object.hash(row, col);

  @override
  String toString() => 'BoardCell($row, $col)';
}
