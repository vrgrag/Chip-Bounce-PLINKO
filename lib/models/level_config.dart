import 'dart:math';

import '../theme/app_theme.dart';

/// Difficulty tuning for a single memory-game level.
class LevelConfig {
  final int level;
  final int rows;
  final int cols;
  final int ballsCount;
  final int colorsCount;
  final Duration demoDuration;

  const LevelConfig({
    required this.level,
    required this.rows,
    required this.cols,
    required this.ballsCount,
    required this.colorsCount,
    required this.demoDuration,
  });

  int get totalCells => rows * cols;

  /// Deterministic-ish progression that stays inside a portrait grid.
  factory LevelConfig.forLevel(int level) {
    final int rows;
    final int cols;
    if (level <= 3) {
      rows = 3;
      cols = 3;
    } else if (level <= 8) {
      rows = 4;
      cols = 4;
    } else if (level <= 15) {
      rows = 5;
      cols = 4;
    } else {
      rows = 6;
      cols = 4;
    }
    final total = rows * cols;
    final maxBalls = max(3, (total * 0.7).floor());
    final balls = min(2 + level, maxBalls);
    final colors = min(
      3 + ((level - 1) ~/ 2),
      AppColors.gameBallColors.length,
    );
    final demoMs = max(1800, 4500 - level * 180);
    return LevelConfig(
      level: level,
      rows: rows,
      cols: cols,
      ballsCount: balls,
      colorsCount: colors,
      demoDuration: Duration(milliseconds: demoMs),
    );
  }
}
