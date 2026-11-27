import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tetris_game/values.dart';

void main() {
  test('every tetromino has a color', () {
    expect(tetrominoColor.keys.toSet(), Tetromino.values.toSet());
  });

  test('tetromino colors are fully opaque so blocks never look faded', () {
    for (final Color color in tetrominoColor.values) {
      expect(color.a, 1.0);
    }
  });

  test('each tetromino color is distinct', () {
    expect(tetrominoColor.values.toSet().length, Tetromino.values.length);
  });
}
