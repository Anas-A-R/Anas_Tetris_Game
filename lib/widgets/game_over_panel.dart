import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

const Color _panelColor = Color.fromARGB(255, 57, 15, 64);
const Color _accentColor = Color.fromARGB(255, 217, 0, 255);
const double _overlayAlpha = 0.8;
const double _panelAlpha = 0.9;
const double _panelMaxWidth = 330;
const double _panelPadding = 20;
const double _panelMargin = 16;
const double _panelRadius = 20;
const double _panelBorder = 5;
const double _titleSize = 32;
const double _statSize = 20;
const double _gap = 16;
const double _buttonSize = 64;
const double _buttonIconSize = 36;
const double _badgeIconSize = 20;
const Duration _titleDuration = Duration(milliseconds: 400);
const Duration _badgeDuration = Duration(milliseconds: 1200);

class GameOverPanel extends StatelessWidget {
  final String title;
  final int score;
  final int best;
  final int level;
  final bool isNewBest;
  final VoidCallback onPrimary;
  final IconData primaryIcon;
  final VoidCallback onHome;

  const GameOverPanel({
    super.key,
    required this.title,
    required this.score,
    required this.best,
    required this.level,
    required this.isNewBest,
    required this.onPrimary,
    required this.primaryIcon,
    required this.onHome,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: _overlayAlpha),
      child: Center(
        child: SingleChildScrollView(
          child: Container(
            constraints: const BoxConstraints(maxWidth: _panelMaxWidth),
            margin: const EdgeInsets.all(_panelMargin),
            padding: const EdgeInsets.all(_panelPadding),
            decoration: BoxDecoration(
              color: _panelColor.withValues(alpha: _panelAlpha),
              borderRadius: BorderRadius.circular(_panelRadius),
              border: Border.all(color: _accentColor, width: _panelBorder),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildTitle(),
                const SizedBox(height: _gap),
                _StatRow(label: 'Score', value: '$score'),
                _StatRow(label: 'Level', value: '$level'),
                _StatRow(label: 'Best', value: '$best'),
                if (isNewBest) ...[
                  const SizedBox(height: _gap),
                  const _NewBestBadge(),
                ],
                const SizedBox(height: _gap),
                _buildButtons(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTitle() {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        title,
        style: GoogleFonts.orbitron(
          fontSize: _titleSize,
          fontWeight: FontWeight.bold,
          color: Colors.white,
          letterSpacing: 1,
        ),
      ).animate().fadeIn(duration: _titleDuration).slideY(begin: -0.2),
    );
  }

  Widget _buildButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _RoundButton(icon: Icons.home, tooltip: 'Home', onPressed: onHome),
        _RoundButton(
          icon: primaryIcon,
          tooltip: 'Continue',
          onPressed: onPrimary,
        ),
      ],
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;

  const _StatRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final TextStyle labelStyle = GoogleFonts.poppins(
      fontSize: _statSize,
      color: Colors.white70,
    );
    final TextStyle valueStyle = GoogleFonts.poppins(
      fontSize: _statSize,
      fontWeight: FontWeight.bold,
      color: Colors.amber,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: labelStyle),
        Text(value, style: valueStyle),
      ],
    );
  }
}

class _NewBestBadge extends StatelessWidget {
  const _NewBestBadge();

  @override
  Widget build(BuildContext context) {
    return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.emoji_events,
              color: Colors.amber,
              size: _badgeIconSize,
            ),
            const SizedBox(width: 8),
            Text(
              'NEW BEST!',
              style: GoogleFonts.orbitron(
                fontSize: _badgeIconSize,
                fontWeight: FontWeight.bold,
                color: Colors.amber,
              ),
            ),
          ],
        )
        .animate(onPlay: (AnimationController c) => c.repeat(reverse: true))
        .scaleXY(begin: 1, end: 1.1, duration: _badgeDuration)
        .shimmer(duration: _badgeDuration, color: Colors.white);
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _buttonSize,
      height: _buttonSize,
      child: IconButton.filled(
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(backgroundColor: _accentColor),
        icon: Icon(icon, color: Colors.white, size: _buttonIconSize),
      ),
    );
  }
}
