import 'package:flutter/material.dart';

enum PixelStyle { filled, flash }

class Pixel extends StatelessWidget {
  static const double _margin = 1;
  static const double _radius = 4;
  static const double _filledBorderAlpha = 0.2;
  static const double _flashBlur = 8;
  static const double _flashGlowAlpha = 0.8;

  final Color color;
  final String text;
  final PixelStyle style;

  const Pixel({
    required this.color,
    this.text = '',
    this.style = PixelStyle.filled,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(_margin),
      decoration: _decoration(),
    );
  }

  BoxDecoration _decoration() {
    final BorderRadius radius = BorderRadius.circular(_radius);
    switch (style) {
      case PixelStyle.filled:
        return BoxDecoration(
          color: color,
          borderRadius: radius,
          border: Border.all(
            color: Colors.white.withValues(alpha: _filledBorderAlpha),
          ),
        );
      case PixelStyle.flash:
        return BoxDecoration(
          color: Colors.white,
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: Colors.white.withValues(alpha: _flashGlowAlpha),
              blurRadius: _flashBlur,
            ),
          ],
        );
    }
  }
}
