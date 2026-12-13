import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Four team colours. Each team also gets a shape so the score is clear
/// without colour (colour-blind players, bright sun).
enum TeamShape { circle, square, triangle, star }

class AppTeam {
  const AppTeam(
      {required this.color,
      required this.shape,
      this.onColor = AppColors.onTeam});

  final Color color;
  final Color onColor;
  final TeamShape shape;
}

class AppTeams {
  AppTeams._();

  static const List<TeamShape> shapes = [
    TeamShape.circle,
    TeamShape.square,
    TeamShape.triangle,
    TeamShape.star,
  ];

  static AppTeam team(int index) => AppTeam(
        color: AppColors.teams[index % AppColors.teams.length],
        shape: shapes[index % shapes.length],
      );

  static Color color(int index) =>
      AppColors.teams[index % AppColors.teams.length];

  static TeamShape shape(int index) => shapes[index % shapes.length];
}

/// A small, filled team mark. Decorative: the team name is always nearby.
class TeamMark extends StatelessWidget {
  const TeamMark({
    super.key,
    required this.teamIndex,
    this.size = 16,
    this.color,
  });

  final int teamIndex;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final mark = AppTeams.team(teamIndex);
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _TeamMarkPainter(
          color: color ?? mark.color,
          shape: mark.shape,
        ),
      ),
    );
  }
}

class _TeamMarkPainter extends CustomPainter {
  _TeamMarkPainter({required this.color, required this.shape});

  final Color color;
  final TeamShape shape;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..isAntiAlias = true;
    final rect = Offset.zero & size;
    switch (shape) {
      case TeamShape.circle:
        canvas.drawCircle(rect.center, size.shortestSide / 2, paint);
      case TeamShape.square:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            rect,
            Radius.circular(size.shortestSide * 0.18),
          ),
          paint,
        );
      case TeamShape.triangle:
        final path = Path()
          ..moveTo(size.width / 2, size.height * 0.06)
          ..lineTo(size.width * 0.94, size.height * 0.94)
          ..lineTo(size.width * 0.06, size.height * 0.94)
          ..close();
        canvas.drawPath(path, paint);
      case TeamShape.star:
        canvas.drawPath(_starPath(size), paint);
    }
  }

  Path _starPath(Size size) {
    final path = Path();
    final center = size.center(Offset.zero);
    final outer = size.shortestSide / 2;
    final inner = outer * 0.45;
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? outer : inner;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final point = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_TeamMarkPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.shape != shape;
}
