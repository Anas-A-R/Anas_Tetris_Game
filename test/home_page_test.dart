import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tetris_game/game_board.dart';
import 'package:tetris_game/home_page.dart';
import 'package:tetris_game/services/high_score_service.dart';

import 'support/fake_sound_player.dart';

void main() {
  setUpAll(() {
    // Tests have no network; fall back to the default font instead of fetching.
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<void> pumpHomePage(WidgetTester tester, {int? savedBest}) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      if (savedBest != null) HighScoreService.storageKey: savedBest,
    });
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(
          highScores: HighScoreService(prefs),
          sounds: fakeSoundService(prefs, FakeSoundPlayer()),
        ),
      ),
    );
  }

  testWidgets('background uses the gradient and no asset image', (
    WidgetTester tester,
  ) async {
    await pumpHomePage(tester);

    final Iterable<BoxDecoration> decorations =
        tester
            .widgetList<Container>(find.byType(Container))
            .map((Container c) => c.decoration)
            .whereType<BoxDecoration>();
    final BoxDecoration background = decorations.firstWhere(
      (BoxDecoration d) => d.gradient != null,
    );

    expect(background.gradient, isA<LinearGradient>());
    expect(background.image, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows the title, start button, best score and footer', (
    WidgetTester tester,
  ) async {
    await pumpHomePage(tester, savedBest: 1200);

    expect(find.text('Tetris Game'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
    expect(find.text('Best: 1200'), findsOneWidget);
    expect(find.text('Developed By Anas'), findsOneWidget);
  });

  testWidgets('best score is 0 when nothing is saved', (
    WidgetTester tester,
  ) async {
    await pumpHomePage(tester);

    expect(find.text('Best: 0'), findsOneWidget);
  });

  testWidgets('Start opens the game board', (WidgetTester tester) async {
    await pumpHomePage(tester);

    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();

    expect(find.byType(GameBoard), findsOneWidget);
    // Pause first so no gravity timer is left pending, then go home.
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    expect(find.text('Paused'), findsOneWidget);
    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    expect(find.byType(GameBoard), findsNothing);
  });
}
