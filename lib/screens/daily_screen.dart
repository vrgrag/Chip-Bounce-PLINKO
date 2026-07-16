import 'package:flutter/material.dart';

import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/neon_widgets.dart';
import '../wire/trail_pulse.dart';
import 'game_screen.dart';

class DailyQuest {
  final String title;
  final String description;
  final int target;
  final int current;
  final IconData icon;
  final Color color;

  const DailyQuest({
    required this.title,
    required this.description,
    required this.target,
    required this.current,
    required this.icon,
    required this.color,
  });

  double get progress =>
      target == 0 ? 0 : (current / target).clamp(0.0, 1.0).toDouble();
  bool get done => current >= target;
}

class DailyScreen extends StatefulWidget {
  const DailyScreen({super.key});

  @override
  State<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends State<DailyScreen> {
  @override
  void initState() {
    super.initState();
    Trail.screen('daily');
  }

  @override
  Widget build(BuildContext context) {
    final s = StorageService.instance;
    final quests = [
      DailyQuest(
        title: 'Level Explorer',
        description: 'Play 5 levels today',
        target: 5,
        current: (s.solvedTotal % 5) + (s.solvedTotal > 0 ? 1 : 0),
        icon: Icons.explore_rounded,
        color: AppColors.neonCyan,
      ),
      DailyQuest(
        title: 'Sharp Memory',
        description: 'Complete 10 combinations correctly',
        target: 10,
        current: (s.solvedTotal % 10),
        icon: Icons.memory_rounded,
        color: AppColors.neonPurple,
      ),
      DailyQuest(
        title: 'On Fire',
        description: 'Reach a streak of 5',
        target: 5,
        current: s.currentStreak.clamp(0, 5),
        icon: Icons.local_fire_department_rounded,
        color: AppColors.neonPink,
      ),
      DailyQuest(
        title: 'High Roller',
        description: 'Score 1000 points',
        target: 1000,
        current: s.bestScore.clamp(0, 1000),
        icon: Icons.emoji_events_rounded,
        color: AppColors.neonCyan,
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.bgDeep,
      body: AnimatedNeonBackground(
        assetImage: 'assets/bg2_asset.webp',
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          color: AppColors.textPrimary),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'DAILY QUESTS',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Play to advance your daily goals and unlock streak bonuses.',
                  style: TextStyle(color: AppColors.textDim, fontSize: 12),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: ListView.separated(
                    itemBuilder: (_, i) => _QuestCard(quest: quests[i]),
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemCount: quests.length,
                  ),
                ),
                const SizedBox(height: 8),
                NeonButton(
                  label: 'PLAY NOW',
                  icon: Icons.play_arrow_rounded,
                  color: AppColors.neonCyan,
                  onTap: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const GameScreen()),
                    );
                  },
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuestCard extends StatelessWidget {
  final DailyQuest quest;
  const _QuestCard({required this.quest});

  @override
  Widget build(BuildContext context) {
    return NeonPanel(
      borderColor: quest.color,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: quest.color.withValues(alpha: 0.15),
              border: Border.all(color: quest.color.withValues(alpha: 0.7)),
            ),
            child: Icon(quest.icon, color: quest.color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        quest.title,
                        style: TextStyle(
                          color: quest.color,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                    if (quest.done)
                      const Icon(Icons.check_circle_rounded,
                          color: AppColors.neonCyan, size: 20),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  quest.description,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: quest.progress,
                    minHeight: 8,
                    backgroundColor: Colors.black.withValues(alpha: 0.4),
                    valueColor: AlwaysStoppedAnimation(quest.color),
                  ),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${quest.current}/${quest.target}',
                    style: const TextStyle(
                      color: AppColors.textDim,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
