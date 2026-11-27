import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tetris_game/game/tetris_engine.dart';
import 'package:tetris_game/game_board.dart';
import 'package:tetris_game/services/high_score_service.dart';
import 'package:tetris_game/services/sound_service.dart';
import 'package:tetris_game/values.dart';
import 'package:tetris_game/widgets/game_over_panel.dart';
import 'package:tetris_game/widgets/piece_preview.dart';

import 'support/fake_sound_player.dart';

void main() {
  late FakeSoundPlayer soundPlayer;

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<(TetrisEngine, HighScoreService)> pumpBoard(
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final HighScoreService highScores = HighScoreService(prefs);
    soundPlayer = FakeSoundPlayer();
    final TetrisEngine engine = TetrisEngine(random: Random(1));
    await tester.pumpWidget(
      MaterialApp(
        home: GameBoard(
          highScores: highScores,
          sounds: fakeSoundService(prefs, soundPlayer),
          engine: engine,
        ),
      ),
    );
    return (engine, highScores);
  }

  /// Pauses the game so no gravity timer is pending when the test ends.
  Future<void> pause(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows HUD, hold and next previews', (WidgetTester tester) async {
    final (TetrisEngine engine, _) = await pumpBoard(tester);

    expect(find.text('Score: 0'), findsOneWidget);
    expect(find.text('Lv 1'), findsOneWidget);
    expect(find.byType(PiecePreview), findsNWidgets(2));
    expect(find.text('NEXT'), findsOneWidget);
    expect(find.text('HOLD'), findsOneWidget);
    expect(engine.isGameOver, isFalse);
    await pause(tester);
  });

  testWidgets('Drop button hard-drops and scores points', (
    WidgetTester tester,
  ) async {
    final (TetrisEngine engine, _) = await pumpBoard(tester);

    await tester.tap(find.byTooltip('Drop'));
    await tester.pump();

    expect(engine.score, greaterThan(0));
    expect(find.text('Score: ${engine.score}'), findsOneWidget);
    await pause(tester);
  });

  testWidgets('Hold button swaps the two pieces on every press', (
    WidgetTester tester,
  ) async {
    final (TetrisEngine engine, _) = await pumpBoard(tester);
    final Tetromino first = engine.currentType;

    await tester.tap(find.byTooltip('Hold'));
    await tester.pump();
    final Tetromino second = engine.currentType;
    expect(engine.heldType, first);

    await tester.tap(find.byTooltip('Hold'));
    await tester.pump();
    expect(engine.currentType, first);
    expect(engine.heldType, second);

    await tester.tap(find.byTooltip('Hold'));
    await tester.pump();
    expect(engine.currentType, second);
    expect(engine.heldType, first);
    await pause(tester);
  });

  testWidgets('pause shows the panel and resume hides it', (
    WidgetTester tester,
  ) async {
    await pumpBoard(tester);

    await pause(tester);
    expect(find.text('Paused'), findsOneWidget);

    await tester.tap(find.byTooltip('Continue'));
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    expect(find.byType(GameOverPanel), findsNothing);
    await pause(tester);
  });

  testWidgets('controls are ignored while paused', (WidgetTester tester) async {
    final (TetrisEngine engine, _) = await pumpBoard(tester);
    await pause(tester);
    final int scoreBefore = engine.score;

    await tester.tap(find.byTooltip('Drop'), warnIfMissed: false);
    await tester.pump();

    expect(engine.score, scoreBefore);
  });

  testWidgets('game over shows the panel and saves the best score', (
    WidgetTester tester,
  ) async {
    final (TetrisEngine engine, HighScoreService highScores) = await pumpBoard(
      tester,
    );

    while (!engine.isGameOver) {
      await tester.tap(find.byTooltip('Drop'), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Game Over'), findsOneWidget);
    expect(highScores.best, engine.score);
  });

  group('board gestures', () {
    final Finder board = find.byType(AspectRatio);

    testWidgets('swipe up holds the piece', (WidgetTester tester) async {
      final (TetrisEngine engine, _) = await pumpBoard(tester);
      final Tetromino first = engine.currentType;

      await tester.fling(board, const Offset(0, -200), 2000);
      await tester.pump();

      expect(engine.heldType, first);
      await pause(tester);
    });

    testWidgets('swipe down hard-drops', (WidgetTester tester) async {
      final (TetrisEngine engine, _) = await pumpBoard(tester);

      await tester.fling(board, const Offset(0, 200), 2000);
      await tester.pump();

      expect(engine.score, greaterThan(0));
      await pause(tester);
    });

    testWidgets('tap on the board rotates', (WidgetTester tester) async {
      final (TetrisEngine engine, _) = await pumpBoard(tester);
      // Let the piece fall into the board so rotation has room.
      await tester.pump(engine.tickInterval * 3);
      final List<Object> before = List<Object>.of(engine.activeCells);

      await tester.tap(board);
      await tester.pump();

      expect(engine.activeCells, isNot(before));
      await pause(tester);
    });

    testWidgets('horizontal drag moves the piece', (WidgetTester tester) async {
      final (TetrisEngine engine, _) = await pumpBoard(tester);
      final int startCol = engine.activeCells.first.col;
      final double cellSize = tester.getSize(board).width / engine.columns;

      await tester.drag(board, Offset(cellSize * 2.5, 0));
      await tester.pump();

      expect(engine.activeCells.first.col, startCol + 2);
      await pause(tester);
    });
  });

  group('sound effects', () {
    testWidgets('drop, rotate and hold play their sounds', (
      WidgetTester tester,
    ) async {
      final (TetrisEngine engine, _) = await pumpBoard(tester);
      await tester.pump(engine.tickInterval * 3);

      await tester.tap(find.byTooltip('Rotate'));
      await tester.tap(find.byTooltip('Hold'));
      await tester.tap(find.byTooltip('Drop'));
      await tester.pump();

      expect(soundPlayer.played, <GameSound>[
        GameSound.rotate,
        GameSound.hold,
        GameSound.drop,
      ]);
      await pause(tester);
    });

    testWidgets('mute button silences sounds and toggles its icon', (
      WidgetTester tester,
    ) async {
      await pumpBoard(tester);

      await tester.tap(find.byTooltip('Mute'));
      await tester.pump();
      await tester.tap(find.byTooltip('Drop'));
      await tester.pump();

      expect(soundPlayer.played, isEmpty);
      expect(find.byIcon(Icons.volume_off), findsOneWidget);
      await pause(tester);
    });

    testWidgets('game over plays the game over sound', (
      WidgetTester tester,
    ) async {
      final (TetrisEngine engine, _) = await pumpBoard(tester);

      while (!engine.isGameOver) {
        await tester.tap(find.byTooltip('Drop'), warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 200));
      }

      // Let the game-over panel's delayed entrance animation finish.
      await tester.pump(const Duration(milliseconds: 500));
      expect(soundPlayer.played.last, GameSound.gameOver);
    });
  });
}
