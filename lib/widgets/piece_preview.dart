import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tetris_game/game/board_cell.dart';
import 'package:tetris_game/game/tetromino_shapes.dart';
import 'package:tetris_game/values.dart';

const Color _boxColor = Color.fromARGB(255, 30, 10, 36);
const Color _borderColor = Color.fromARGB(255, 217, 0, 255);
const double _borderAlpha = 0.5;
const double _boxRadius = 10;
const double _boxPadding = 6;
const double _labelSize = 10;
const double _labelGap = 4;
const double _cellGap = 1;
const double _cellRadius = 2;
const int _gridSize = 4;

class PiecePreview extends StatelessWidget {
  final String label;
  final Tetromino? type;
  final double cellSize;

  const PiecePreview({
    super.key,
    required this.label,
    required this.type,
    this.cellSize = 14,
  });

  @override
  Widget build(BuildContext context) {
    final double gridExtent = cellSize * _gridSize;
    return Container(
      padding: const EdgeInsets.all(_boxPadding),
      decoration: BoxDecoration(
        color: _boxColor,
        borderRadius: BorderRadius.circular(_boxRadius),
        border: Border.all(color: _borderColor.withValues(alpha: _borderAlpha)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.orbitron(
              color: Colors.white70,
              fontSize: _labelSize,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: _labelGap),
          SizedBox(
            width: gridExtent,
            height: gridExtent,
            child:
                type == null ? null : _PieceCells(type: type!, cell: cellSize),
          ),
        ],
      ),
    );
  }
}

class _PieceCells extends StatelessWidget {
  final Tetromino type;
  final double cell;

  const _PieceCells({required this.type, required this.cell});

  @override
  Widget build(BuildContext context) {
    final List<BoardCell> cells = spawnShapes[type]!;
    int maxRow = 0;
    int maxCol = 0;
    for (final BoardCell c in cells) {
      if (c.row > maxRow) maxRow = c.row;
      if (c.col > maxCol) maxCol = c.col;
    }
    final double offsetX = (_gridSize - (maxCol + 1)) * cell / 2;
    final double offsetY = (_gridSize - (maxRow + 1)) * cell / 2;
    final Color color = tetrominoColor[type]!;
    return Stack(
      children: [
        for (final BoardCell c in cells)
          Positioned(
            left: offsetX + c.col * cell,
            top: offsetY + c.row * cell,
            width: cell,
            height: cell,
            child: Padding(
              padding: const EdgeInsets.all(_cellGap),
              child: DecoratedBox(
                key: const ValueKey('preview-cell'),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(_cellRadius),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
