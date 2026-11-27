import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tetris_game/services/high_score_service.dart';

Future<HighScoreService> _build(Map<String, Object> initial) async {
  SharedPreferences.setMockInitialValues(initial);
  return HighScoreService(await SharedPreferences.getInstance());
}

void main() {
  const String key = HighScoreService.storageKey;

  test('empty storage gives best 0', () async {
    final HighScoreService service = await _build(<String, Object>{});
    expect(service.best, 0);
  });

  test('higher score is saved and returns true', () async {
    final HighScoreService service = await _build(<String, Object>{key: 100});
    expect(await service.submit(250), isTrue);
    expect(service.best, 250);
  });

  test('first positive score on empty storage is a new best', () async {
    final HighScoreService service = await _build(<String, Object>{});
    expect(await service.submit(10), isTrue);
    expect(service.best, 10);
  });

  test('lower score returns false and keeps best', () async {
    final HighScoreService service = await _build(<String, Object>{key: 100});
    expect(await service.submit(50), isFalse);
    expect(service.best, 100);
  });

  test('equal score returns false and keeps best', () async {
    final HighScoreService service = await _build(<String, Object>{key: 100});
    expect(await service.submit(100), isFalse);
    expect(service.best, 100);
  });

  test('negative score throws ArgumentError', () async {
    final HighScoreService service = await _build(<String, Object>{key: 100});
    expect(() => service.submit(-1), throwsArgumentError);
    expect(service.best, 100);
  });

  test('wrong stored type is treated as 0', () async {
    final HighScoreService service = await _build(<String, Object>{
      key: 'oops',
    });
    expect(service.best, 0);
    expect(await service.submit(5), isTrue);
  });

  test('negative stored value is treated as 0', () async {
    final HighScoreService service = await _build(<String, Object>{key: -40});
    expect(service.best, 0);
  });

  test('best persists across service instances', () async {
    final HighScoreService first = await _build(<String, Object>{});
    await first.submit(321);
    final HighScoreService second = HighScoreService(
      await SharedPreferences.getInstance(),
    );
    expect(second.best, 321);
  });
}
