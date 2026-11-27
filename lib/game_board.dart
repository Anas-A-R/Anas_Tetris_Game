import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tetris_game/game/board_cell.dart';
import 'package:tetris_game/game/tetris_engine.dart';
import 'package:tetris_game/pixel.dart';
import 'package:tetris_game/services/high_score_service.dart';
import 'package:tetris_game/services/sound_service.dart';
import 'package:tetris_game/values.dart';
import 'package:tetris_game/widgets/game_over_panel.dart';
import 'package:tetris_game/widgets/piece_preview.dart';

const Duration _lineFlashDuration = Duration(milliseconds: 180);
const double _swipeDropVelocity = 900;
const double _swipeHoldVelocity = -900;
const Color _emptyCellColor = Color(0xCC9E9E9E);
const double _ghostTintAlpha = 0.35;
const double _controlButtonSize = 48;
const double _controlIconSize = 28;
const double _controlRadius = 12;
const double _controlBorderWidth = 2;
const double _hudFontSize = 16;
const double _pausedOpacity = 0.4;

class GameBoard extends StatefulWidget {
  const GameBoard({
    super.key,
    required this.highScores,
    required this.sounds,
    this.engine,
  });

  final HighScoreService highScores;
  final SoundService sounds;

  /// Injectable for tests; a fresh engine is created when null.
  final TetrisEngine? engine;

  @override
  State<GameBoard> createState() => _GameBoardState();
}

class _GameBoardState extends State<GameBoard> with WidgetsBindingObserver {
  late final TetrisEngine _engine = widget.engine ?? TetrisEngine();
  Timer? _gravityTimer;
  Set<int> _flashRows = <int>{};
  bool _isPaused = false;
  bool _isNewBest = false;
  double _dragDx = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleGravity();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _gravityTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _pause();
  }

  bool get _isRunning => !_isPaused && !_engine.isGameOver;

  void _scheduleGravity() {
    _gravityTimer?.cancel();
    if (!_isRunning) return;
    _gravityTimer = Timer(_engine.tickInterval, () {
      final int levelBefore = _engine.level;
      _handleOutcome(_engine.tick(), levelBefore: levelBefore);
    });
  }

  /// Applies the result of a gravity step or hard drop, then keeps the loop going.
  void _handleOutcome(StepOutcome outcome, {int? levelBefore}) {
    if (!mounted) return;
    final List<int> cleared = _engine.lastClearedRows;
    setState(() => _flashRows = cleared.toSet());
    if (outcome == StepOutcome.gameOver) {
      _gravityTimer?.cancel();
      HapticFeedback.vibrate();
      widget.sounds.play(GameSound.gameOver);
      _saveScore();
      return;
    }
    if (cleared.isNotEmpty) {
      HapticFeedback.heavyImpact();
      final bool leveledUp = levelBefore != null && _engine.level > levelBefore;
      widget.sounds.play(leveledUp ? GameSound.levelUp : GameSound.lineClear);
      _gravityTimer?.cancel();
      _gravityTimer = Timer(_lineFlashDuration, () {
        if (!mounted) return;
        setState(() => _flashRows = <int>{});
        _scheduleGravity();
      });
      return;
    }
    _scheduleGravity();
  }

  Future<void> _saveScore() async {
    try {
      final bool isNewBest = await widget.highScores.submit(_engine.score);
      if (mounted) setState(() => _isNewBest = isNewBest);
    } on StateError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not save score: $error')));
    }
  }

  void _act(bool Function() action, GameSound sound) {
    if (!_isRunning) return;
    if (!action()) return;
    HapticFeedback.selectionClick();
    widget.sounds.play(sound);
    setState(() {});
  }

  void _hardDrop() {
    if (!_isRunning) return;
    HapticFeedback.mediumImpact();
    widget.sounds.play(GameSound.drop);
    _gravityTimer?.cancel();
    final int levelBefore = _engine.level;
    _handleOutcome(_engine.hardDrop(), levelBefore: levelBefore);
  }

  Future<void> _toggleMute() async {
    try {
      await widget.sounds.setMuted(!widget.sounds.isMuted);
      if (mounted) setState(() {});
    } on StateError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  void _pause() {
    if (!_isRunning) return;
    _gravityTimer?.cancel();
    setState(() => _isPaused = true);
  }

  void _resume() {
    setState(() => _isPaused = false);
    _scheduleGravity();
  }

  void _restart() {
    _engine.reset();
    setState(() {
      _isPaused = false;
      _isNewBest = false;
      _flashRows = <int>{};
    });
    _scheduleGravity();
  }

  void _onDragUpdate(DragUpdateDetails details, double cellSize) {
    _dragDx += details.delta.dx;
    while (_dragDx.abs() >= cellSize) {
      final bool movingRight = _dragDx > 0;
      _act(movingRight ? _engine.moveRight : _engine.moveLeft, GameSound.move);
      _dragDx -= movingRight ? cellSize : -cellSize;
    }
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    final double velocity = details.primaryVelocity ?? 0;
    if (velocity > _swipeDropVelocity) _hardDrop();
    if (velocity < _swipeHoldVelocity) _act(_engine.hold, GameSound.hold);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black87,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _buildHud(),
                _buildPreviews(),
                Expanded(child: _buildBoard()),
                _buildControls(),
              ],
            ),
            if (_engine.isGameOver || _isPaused) _buildOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildOverlay() {
    final bool paused = _isPaused && !_engine.isGameOver;
    return GameOverPanel(
      title: paused ? 'Paused' : 'Game Over',
      score: _engine.score,
      best: widget.highScores.best,
      level: _engine.level,
      isNewBest: !paused && _isNewBest,
      primaryIcon: paused ? Icons.play_arrow_outlined : Icons.refresh,
      onPrimary: paused ? _resume : _restart,
      onHome: () => Navigator.pop(context),
    );
  }

  Widget _buildHud() {
    final TextStyle style = GoogleFonts.poppins(
      color: Colors.white,
      fontSize: _hudFontSize,
      fontWeight: FontWeight.w800,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          Expanded(child: Text('Score: ${_engine.score}', style: style)),
          Text('Lv ${_engine.level}', style: style),
          const SizedBox(width: 16),
          Text('Lines ${_engine.linesCleared}', style: style),
          const SizedBox(width: 12),
          _ControlButton(
            icon: widget.sounds.isMuted ? Icons.volume_off : Icons.volume_up,
            tooltip: widget.sounds.isMuted ? 'Unmute' : 'Mute',
            onTap: _toggleMute,
          ),
          const SizedBox(width: 8),
          _ControlButton(icon: Icons.pause, tooltip: 'Pause', onTap: _pause),
        ],
      ),
    );
  }

  Widget _buildPreviews() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          GestureDetector(
            onTap: () => _act(_engine.hold, GameSound.hold),
            child: PiecePreview(label: 'HOLD', type: _engine.heldType),
          ),
          PiecePreview(label: 'NEXT', type: _engine.nextType),
        ],
      ),
    );
  }

  Widget _buildBoard() {
    return Center(
      child: AspectRatio(
        aspectRatio: _engine.columns / _engine.rows,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double cellSize = constraints.maxWidth / _engine.columns;
            return GestureDetector(
              // Cells are not hit-testable; accept touches anywhere on the board.
              behavior: HitTestBehavior.opaque,
              // Count drag distance from touch-down so no cell is lost to the slop.
              dragStartBehavior: DragStartBehavior.down,
              onTap: () => _act(_engine.rotate, GameSound.rotate),
              onHorizontalDragStart: (_) => _dragDx = 0,
              onHorizontalDragUpdate:
                  (DragUpdateDetails d) => _onDragUpdate(d, cellSize),
              onVerticalDragEnd: _onVerticalDragEnd,
              child: Opacity(
                opacity: _isRunning ? 1 : _pausedOpacity,
                child: _buildGrid(),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildGrid() {
    final Set<BoardCell> active = _engine.activeCells.toSet();
    final Set<BoardCell> ghost = _engine.ghostCells.toSet();
    return Column(
      children: List<Widget>.generate(_engine.rows, (int row) {
        return Expanded(
          child: Row(
            children: List<Widget>.generate(_engine.columns, (int col) {
              return Expanded(
                child: _buildCell(BoardCell(row, col), active, ghost),
              );
            }),
          ),
        );
      }),
    );
  }

  Widget _buildCell(
    BoardCell cell,
    Set<BoardCell> active,
    Set<BoardCell> ghost,
  ) {
    if (_flashRows.contains(cell.row)) {
      return const Pixel(color: Colors.white, style: PixelStyle.flash);
    }
    final Color pieceColor = tetrominoColor[_engine.currentType]!;
    if (active.contains(cell)) return Pixel(color: pieceColor);
    final Tetromino? landed = _engine.cellAt(cell.row, cell.col);
    if (landed != null) return Pixel(color: tetrominoColor[landed]!);
    if (ghost.contains(cell)) {
      // Landing preview: a faint tint of the piece on the empty cell.
      return Pixel(
        color: Color.alphaBlend(
          pieceColor.withValues(alpha: _ghostTintAlpha),
          _emptyCellColor,
        ),
      );
    }
    return const Pixel(color: _emptyCellColor);
  }

  Widget _buildControls() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _ControlButton(
            icon: Icons.keyboard_arrow_left,
            tooltip: 'Left',
            onTap: () => _act(_engine.moveLeft, GameSound.move),
          ),
          _ControlButton(
            icon: Icons.rotate_right,
            tooltip: 'Rotate',
            onTap: () => _act(_engine.rotate, GameSound.rotate),
          ),
          _ControlButton(
            icon: Icons.keyboard_double_arrow_down,
            tooltip: 'Drop',
            onTap: _hardDrop,
          ),
          _ControlButton(
            icon: Icons.swap_vert,
            tooltip: 'Hold',
            onTap: () => _act(_engine.hold, GameSound.hold),
          ),
          _ControlButton(
            icon: Icons.keyboard_arrow_right,
            tooltip: 'Right',
            onTap: () => _act(_engine.moveRight, GameSound.move),
          ),
        ],
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  const _ControlButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: _controlButtonSize,
          width: _controlButtonSize,
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(_controlRadius),
            border: Border.all(color: Colors.white, width: _controlBorderWidth),
          ),
          child: Icon(icon, color: Colors.white, size: _controlIconSize),
        ),
      ),
    );
  }
}
