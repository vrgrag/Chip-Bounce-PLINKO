import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/level_config.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ball_widget.dart';
import '../widgets/neon_widgets.dart';
import '../wire/trail_pulse.dart';

enum _Phase { intro, demo, recall, feedback, complete, gameOver }

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  final Random _rng = Random();

  late LevelConfig _config;
  int _level = 1;
  int _score = 0;
  int _streak = 0;
  int _lives = 3;
  int _solvedThisSession = 0;

  // Board state.
  late List<int?> _target; // null = empty cell, int = color index
  late List<int?> _placed; // player's placements
  int? _selectedColor;
  int? _selectedCell;

  _Phase _phase = _Phase.intro;
  Timer? _phaseTimer;
  Duration _demoRemaining = Duration.zero;
  DateTime? _recallStartedAt;

  // Feedback state.
  String _feedbackText = '';
  bool _feedbackSuccess = true;
  int _lastLevelReward = 0;

  @override
  void initState() {
    super.initState();
    final s = StorageService.instance;
    _level = s.maxLevel;
    _setupLevel();
    Trail.screen('game');
    Trail.tag('level', '$_level');
  }

  @override
  void dispose() {
    _phaseTimer?.cancel();
    super.dispose();
  }

  void _setupLevel() {
    _config = LevelConfig.forLevel(_level);
    _selectedColor = null;
    _selectedCell = null;
    _target = List<int?>.filled(_config.totalCells, null);
    _placed = List<int?>.filled(_config.totalCells, null);

    // Pick unique cell indices to hold balls.
    final indices = List<int>.generate(_config.totalCells, (i) => i)
      ..shuffle(_rng);
    final chosen = indices.take(_config.ballsCount).toList();

    // Ensure each of the "colorsCount" colors is used at least once when
    // possible so the palette is meaningful.
    final palette =
        List<int>.generate(_config.colorsCount, (i) => i)..shuffle(_rng);
    final assignments = <int>[];
    for (int i = 0; i < _config.ballsCount; i++) {
      assignments.add(palette[i % palette.length]);
    }
    assignments.shuffle(_rng);

    for (int i = 0; i < chosen.length; i++) {
      _target[chosen[i]] = assignments[i];
    }

    setState(() {
      _phase = _Phase.intro;
    });

    _phaseTimer?.cancel();
    _phaseTimer = Timer(const Duration(milliseconds: 900), _startDemo);
  }

  void _startDemo() {
    if (!mounted) return;
    setState(() {
      _phase = _Phase.demo;
      _demoRemaining = _config.demoDuration;
    });
    _phaseTimer?.cancel();
    _phaseTimer =
        Timer.periodic(const Duration(milliseconds: 100), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        _demoRemaining -= const Duration(milliseconds: 100);
        if (_demoRemaining.inMilliseconds <= 0) {
          t.cancel();
          _startRecall();
        }
      });
    });
  }

  void _startRecall() {
    if (!mounted) return;
    setState(() {
      _phase = _Phase.recall;
      _recallStartedAt = DateTime.now();
    });
  }

  Future<void> _handleCellTap(int index) async {
    if (_phase != _Phase.recall) return;
    // Only cells with a target ball are interactive.
    if (_target[index] == null) {
      _hapticError();
      return;
    }

    final selected = _selectedColor;
    if (selected == null) {
      setState(() => _selectedCell = index);
      _hapticLight();
      return;
    }

    // Place the ball.
    setState(() {
      _placed[index] = selected;
      _selectedCell = null;
    });
    _hapticLight();

    // If board is filled, evaluate.
    final done = _boardFilled();
    if (done) {
      await _evaluate();
    }
  }

  void _handleColorTap(int color) {
    if (_phase != _Phase.recall) return;
    setState(() => _selectedColor = color);
    _hapticLight();

    final sel = _selectedCell;
    if (sel != null && _target[sel] != null) {
      setState(() {
        _placed[sel] = color;
        _selectedCell = null;
      });
      if (_boardFilled()) {
        _evaluate();
      }
    }
  }

  bool _boardFilled() {
    for (int i = 0; i < _target.length; i++) {
      if (_target[i] != null && _placed[i] == null) return false;
    }
    return true;
  }

  Future<void> _evaluate() async {
    _phaseTimer?.cancel();

    int correct = 0;
    int wrong = 0;
    for (int i = 0; i < _target.length; i++) {
      final t = _target[i];
      if (t == null) continue;
      if (_placed[i] == t) {
        correct++;
      } else {
        wrong++;
      }
    }

    final success = wrong == 0;
    final elapsed = _recallStartedAt == null
        ? Duration.zero
        : DateTime.now().difference(_recallStartedAt!);
    final storage = StorageService.instance;

    if (success) {
      final base = correct * 50;
      final timeBonus =
          max(0, ((_config.demoDuration.inMilliseconds * 2) - elapsed.inMilliseconds) ~/ 40);
      final streakBonus = _streak * 20;
      final perfectBonus = wrong == 0 ? 100 : 0;
      final reward = base + timeBonus + streakBonus + perfectBonus;
      setState(() {
        _score += reward;
        _streak++;
        _solvedThisSession++;
        _lastLevelReward = reward;
        _feedbackSuccess = true;
        _feedbackText = 'Level $_level cleared!';
        _phase = _Phase.feedback;
      });

      final newBest = max(storage.bestScore, _score);
      final newBestStreak = max(storage.bestStreak, _streak);
      await storage.setBestScore(newBest);
      await storage.setBestStreak(newBestStreak);
      await storage.setCurrentStreak(_streak);
      await storage.setSolvedTotal(storage.solvedTotal + 1);
      await storage.setMaxLevel(max(storage.maxLevel, _level));
      Trail.event('game_level_win');
      Trail.tag('level', '$_level');
      Trail.tag('score', '$_score');
      _hapticSuccess();

      _phaseTimer = Timer(const Duration(milliseconds: 1500), () {
        if (!mounted) return;
        _level++;
        _setupLevel();
      });
    } else {
      _lives--;
      setState(() {
        _streak = 0;
        _feedbackSuccess = false;
        _feedbackText =
            'Missed $wrong of $correct+$wrong. Life lost.';
        _phase = _Phase.feedback;
      });
      await storage.setCurrentStreak(0);
      _hapticError();

      _phaseTimer = Timer(const Duration(milliseconds: 1600), () {
        if (!mounted) return;
        if (_lives <= 0) {
          Trail.event('game_over');
          Trail.tag('level', '$_level');
          Trail.tag('score', '$_score');
          setState(() => _phase = _Phase.gameOver);
          _showGameOverDialog();
        } else {
          _retryLevel();
        }
      });
    }
  }

  Future<void> _showGameOverDialog() async {
    if (!mounted) return;
    final navigator = Navigator.of(context);
    final res = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: AppColors.neonPink.withValues(alpha: 0.7),
            width: 1.4,
          ),
        ),
        title: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.sentiment_dissatisfied_rounded,
                color: AppColors.neonPink, size: 28),
            SizedBox(width: 8),
            Text('GAME OVER',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                )),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _resultRow('Score', '$_score'),
            _resultRow('Best', '${StorageService.instance.bestScore}'),
            _resultRow('Level reached', '$_level'),
            _resultRow('Solved this run', '$_solvedThisSession'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop('menu'),
            child: const Text('Menu',
                style: TextStyle(color: AppColors.textDim)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('retry'),
            child: const Text('Play again',
                style: TextStyle(
                    color: AppColors.neonCyan, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (res == 'retry') {
      _restart();
    } else {
      navigator.pop();
    }
  }

  Widget _resultRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: AppColors.textDim, fontSize: 13)),
          Text(value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              )),
        ],
      ),
    );
  }

  void _retryLevel() {
    setState(() {
      _placed = List<int?>.filled(_config.totalCells, null);
      _selectedCell = null;
      _selectedColor = null;
      _phase = _Phase.intro;
    });
    _phaseTimer?.cancel();
    _phaseTimer = Timer(const Duration(milliseconds: 600), _startDemo);
  }

  void _restart() {
    setState(() {
      _score = 0;
      _streak = 0;
      _lives = 3;
      _solvedThisSession = 0;
      _level = 1;
    });
    _setupLevel();
  }

  // ---------------------- haptics ----------------------
  void _hapticLight() {
    if (StorageService.instance.hapticsOn) HapticFeedback.lightImpact();
  }

  void _hapticSuccess() {
    if (StorageService.instance.hapticsOn) HapticFeedback.mediumImpact();
  }

  void _hapticError() {
    if (StorageService.instance.hapticsOn) HapticFeedback.heavyImpact();
  }

  // ---------------------- UI ----------------------
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        final ok = await _confirmQuit(context);
        if (ok && mounted) {
          navigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.bgDeep,
        body: AnimatedNeonBackground(
          assetImage: 'assets/bg1_asset.webp',
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Column(
                children: [
                  _TopBar(
                    score: _score,
                    best: StorageService.instance.bestScore,
                    level: _level,
                    streak: _streak,
                    lives: _lives,
                    onBack: () async {
                      final navigator = Navigator.of(context);
                      final ok = await _confirmQuit(context);
                      if (ok && mounted) navigator.pop();
                    },
                  ),
                  const SizedBox(height: 10),
                  _PhaseIndicator(
                    phase: _phase,
                    demoRemaining: _demoRemaining,
                    totalDemo: _config.demoDuration,
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: Center(child: _buildBoard()),
                  ),
                  const SizedBox(height: 8),
                  _ColorPalette(
                    colors: List<Color>.generate(
                      _config.colorsCount,
                      (i) => AppColors.gameBallColors[i],
                    ),
                    selected: _selectedColor,
                    onSelected: _handleColorTap,
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 34,
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: _phase == _Phase.feedback
                            ? _FeedbackText(
                                key: ValueKey(_feedbackText),
                                text: _feedbackText,
                                success: _feedbackSuccess,
                                reward: _lastLevelReward,
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBoard() {
    return LayoutBuilder(builder: (context, constraints) {
      final maxW = constraints.maxWidth;
      final maxH = constraints.maxHeight;
      final gridAspect = _config.cols / _config.rows;
      double boardW = maxW;
      double boardH = boardW / gridAspect;
      if (boardH > maxH) {
        boardH = maxH;
        boardW = boardH * gridAspect;
      }
      final cellSize = min(
        (boardW - (_config.cols + 1) * 8) / _config.cols,
        (boardH - (_config.rows + 1) * 8) / _config.rows,
      );
      final width = cellSize * _config.cols + (_config.cols + 1) * 8;
      final height = cellSize * _config.rows + (_config.rows + 1) * 8;

      return Container(
        width: width,
        height: height,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: AppColors.panelBorder.withValues(alpha: 0.9),
            width: 1.4,
          ),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.bgMid.withValues(alpha: 0.9),
              AppColors.bgDeep.withValues(alpha: 0.9),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.neonPurple.withValues(alpha: 0.35),
              blurRadius: 24,
              spreadRadius: 1,
            ),
          ],
        ),
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _config.totalCells,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: _config.cols,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemBuilder: (context, i) => _buildCell(i, cellSize),
        ),
      );
    });
  }

  Widget _buildCell(int index, double size) {
    final target = _target[index];
    final placed = _placed[index];
    final selected = _selectedCell == index;
    final showBall = switch (_phase) {
      _Phase.intro || _Phase.demo => target,
      _Phase.recall => placed,
      _Phase.feedback => placed ?? target,
      _Phase.complete => target,
      _Phase.gameOver => target,
    };

    final isRecallTargetCell = _phase == _Phase.recall && target != null;
    final showQuestion = isRecallTargetCell && placed == null;

    return GestureDetector(
      onTap: () => _handleCellTap(index),
      child: Stack(
        alignment: Alignment.center,
        children: [
          SocketWidget(
            size: size,
            active: selected,
            showQuestionMark: showQuestion,
          ),
          if (showBall != null)
            NeonBall(
              color: AppColors.gameBallColors[showBall],
              size: size * 0.78,
              glowing: _phase != _Phase.feedback ||
                  _placed[index] == _target[index],
            ),
          if (_phase == _Phase.feedback && target != null)
            _feedbackOverlay(index, size),
        ],
      ),
    );
  }

  Widget _feedbackOverlay(int index, double size) {
    final ok = _placed[index] == _target[index];
    return Positioned.fill(
      child: Center(
        child: Container(
          width: size * 0.36,
          height: size * 0.36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: (ok ? AppColors.neonCyan : AppColors.neonPink)
                .withValues(alpha: 0.85),
            boxShadow: [
              BoxShadow(
                color: (ok ? AppColors.neonCyan : AppColors.neonPink)
                    .withValues(alpha: 0.65),
                blurRadius: 12,
              ),
            ],
          ),
          child: Icon(
            ok ? Icons.check_rounded : Icons.close_rounded,
            color: Colors.white,
            size: size * 0.28,
          ),
        ),
      ),
    );
  }

  Future<bool> _confirmQuit(BuildContext context) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: AppColors.neonPurple.withValues(alpha: 0.6),
            width: 1.2,
          ),
        ),
        title: const Text('Quit run?',
            style: TextStyle(
                color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
        content: const Text(
          'Your current game will end. Best scores stay saved.',
          style: TextStyle(color: AppColors.textDim),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep playing',
                style: TextStyle(color: AppColors.neonCyan)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Quit',
                style: TextStyle(color: AppColors.neonPink)),
          ),
        ],
      ),
    );
    return res ?? false;
  }
}

class _TopBar extends StatelessWidget {
  final int score;
  final int best;
  final int level;
  final int streak;
  final int lives;
  final VoidCallback onBack;
  const _TopBar({
    required this.score,
    required this.best,
    required this.level,
    required this.streak,
    required this.lives,
    required this.onBack,
  });

  Widget _stat(String label, String value, Color color, IconData icon) {
    return Expanded(
      child: NeonPanel(
        borderColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: color, size: 12),
                  const SizedBox(width: 3),
                  Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _livesStat() {
    return Expanded(
      child: NeonPanel(
        borderColor: AppColors.neonPink,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.local_fire_department_rounded,
                      color: AppColors.neonPink, size: 12),
                  const SizedBox(width: 3),
                  Text(
                    'X$streak',
                    style: const TextStyle(
                      color: AppColors.neonPink,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(3, (i) {
                  final alive = i < lives;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: Icon(
                      alive
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color:
                          alive ? AppColors.neonPink : AppColors.textDim,
                      size: 14,
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 36,
          height: 36,
          child: IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: AppColors.textPrimary, size: 20),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ),
        const SizedBox(width: 6),
        _stat('LVL', '$level', AppColors.neonCyan, Icons.stairs_rounded),
        const SizedBox(width: 6),
        _stat('SCORE', '$score', AppColors.neonPurple,
            Icons.emoji_events_rounded),
        const SizedBox(width: 6),
        _stat('BEST', '$best', AppColors.neonPink, Icons.star_rounded),
        const SizedBox(width: 6),
        _livesStat(),
      ],
    );
  }
}

class _PhaseIndicator extends StatelessWidget {
  final _Phase phase;
  final Duration demoRemaining;
  final Duration totalDemo;
  const _PhaseIndicator({
    required this.phase,
    required this.demoRemaining,
    required this.totalDemo,
  });

  @override
  Widget build(BuildContext context) {
    final label = switch (phase) {
      _Phase.intro => 'Get ready...',
      _Phase.demo => 'Memorize!',
      _Phase.recall => 'Recall the pattern',
      _Phase.feedback => 'Checking...',
      _Phase.complete => 'Level complete!',
      _Phase.gameOver => 'Game over',
    };
    final color = switch (phase) {
      _Phase.demo => AppColors.neonCyan,
      _Phase.recall => AppColors.neonPink,
      _Phase.feedback => AppColors.neonPurple,
      _ => AppColors.neonPurple,
    };

    return NeonPanel(
      borderColor: color,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            switch (phase) {
              _Phase.demo => Icons.remove_red_eye_rounded,
              _Phase.recall => Icons.psychology_rounded,
              _Phase.feedback => Icons.check_circle_rounded,
              _ => Icons.timer_rounded,
            },
            color: color,
            size: 18,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
          ),
          if (phase == _Phase.demo) ...[
            const SizedBox(width: 10),
            SizedBox(
              width: 90,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  minHeight: 6,
                  value: totalDemo.inMilliseconds == 0
                      ? 0
                      : (demoRemaining.inMilliseconds /
                              totalDemo.inMilliseconds)
                          .clamp(0.0, 1.0),
                  backgroundColor: Colors.black.withValues(alpha: 0.4),
                  valueColor: const AlwaysStoppedAnimation(AppColors.neonCyan),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ColorPalette extends StatelessWidget {
  final List<Color> colors;
  final int? selected;
  final ValueChanged<int> onSelected;
  const _ColorPalette({
    required this.colors,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return NeonPanel(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        final n = colors.length;
        final size = min(52.0, (w - (n + 1) * 6) / n);
        return Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 8,
          children: [
            for (int i = 0; i < colors.length; i++)
              GestureDetector(
                onTap: () => onSelected(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected == i
                          ? Colors.white
                          : Colors.transparent,
                      width: 2,
                    ),
                    boxShadow: selected == i
                        ? [
                            BoxShadow(
                              color: colors[i].withValues(alpha: 0.8),
                              blurRadius: 14,
                            )
                          ]
                        : null,
                  ),
                  child: NeonBall(color: colors[i], size: size),
                ),
              ),
          ],
        );
      }),
    );
  }
}

class _FeedbackText extends StatelessWidget {
  final String text;
  final bool success;
  final int reward;
  const _FeedbackText(
      {super.key,
      required this.text,
      required this.success,
      required this.reward});

  @override
  Widget build(BuildContext context) {
    final color = success ? AppColors.neonCyan : AppColors.neonPink;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          success
              ? Icons.check_circle_rounded
              : Icons.error_rounded,
          color: color,
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
          ),
        ),
        if (success && reward > 0) ...[
          const SizedBox(width: 8),
          Text(
            '+$reward',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ],
    );
  }
}
