import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tetris_game/pixel.dart';
import 'package:tetris_game/values.dart';
import 'package:tetris_game/widgets/game_over_panel.dart';
import 'package:tetris_game/widgets/piece_preview.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

Widget _panel({
  bool isNewBest = false,
  VoidCallback? onPrimary,
  VoidCallback? onHome,
}) {
  return _wrap(
    GameOverPanel(
      title: 'Game Over',
      score: 1234,
      best: 5678,
      level: 7,
      isNewBest: isNewBest,
      onPrimary: onPrimary ?? () {},
      primaryIcon: Icons.replay,
      onHome: onHome ?? () {},
    ),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Pixel', () {
    for (final PixelStyle style in PixelStyle.values) {
      testWidgets('renders $style', (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrap(
            SizedBox(
              width: 20,
              height: 20,
              child: Pixel(color: Colors.red, style: style),
            ),
          ),
        );
        expect(find.byType(Pixel), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('PiecePreview', () {
    for (final Tetromino type in Tetromino.values) {
      testWidgets('draws 4 cells for $type', (WidgetTester tester) async {
        await tester.pumpWidget(_wrap(PiecePreview(label: 'NEXT', type: type)));
        expect(find.byKey(const ValueKey('preview-cell')), findsNWidgets(4));
      });
    }

    testWidgets('draws no cells for null', (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrap(const PiecePreview(label: 'HOLD', type: null)),
      );
      expect(find.byKey(const ValueKey('preview-cell')), findsNothing);
      expect(find.text('HOLD'), findsOneWidget);
    });
  });

  group('GameOverPanel', () {
    testWidgets('shows score, best and level', (WidgetTester tester) async {
      await tester.pumpWidget(_panel());
      await tester.pumpAndSettle();
      expect(find.text('Game Over'), findsOneWidget);
      expect(find.text('1234'), findsOneWidget);
      expect(find.text('5678'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      expect(find.text('NEW BEST!'), findsNothing);
    });

    testWidgets('shows NEW BEST when isNewBest', (WidgetTester tester) async {
      await tester.pumpWidget(_panel(isNewBest: true));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('NEW BEST!'), findsOneWidget);
    });

    testWidgets('buttons call callbacks', (WidgetTester tester) async {
      int primary = 0;
      int home = 0;
      await tester.pumpWidget(
        _panel(onPrimary: () => primary++, onHome: () => home++),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.replay));
      await tester.tap(find.byIcon(Icons.home));
      expect(primary, 1);
      expect(home, 1);
    });

    testWidgets('does not overflow at 320px wide', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_panel(isNewBest: true));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });
  });
}
