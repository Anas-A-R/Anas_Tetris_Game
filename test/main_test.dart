import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tetris_game/home_page.dart';
import 'package:tetris_game/main.dart';
import 'package:tetris_game/services/high_score_service.dart';

import 'support/fake_sound_player.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('app starts on the home page', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      MyApp(
        highScores: HighScoreService(prefs),
        sounds: fakeSoundService(prefs, FakeSoundPlayer()),
      ),
    );

    expect(find.byType(HomePage), findsOneWidget);
    final MaterialApp app = tester.widget<MaterialApp>(
      find.byType(MaterialApp),
    );
    expect(app.title, 'Tetris By Anas');
    expect(tester.takeException(), isNull);
  });
}
