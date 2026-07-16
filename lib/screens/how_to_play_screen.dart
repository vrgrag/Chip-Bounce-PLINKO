import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/neon_widgets.dart';
import '../wire/trail_pulse.dart';

class HowToPlayScreen extends StatefulWidget {
  const HowToPlayScreen({super.key});

  @override
  State<HowToPlayScreen> createState() => _HowToPlayScreenState();
}

class _HowToPlayScreenState extends State<HowToPlayScreen> {
  @override
  void initState() {
    super.initState();
    Trail.screen('how_to_play');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDeep,
      body: AnimatedNeonBackground(
        assetImage: 'assets/bg3_asset.webp',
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
                      'HOW TO PLAY',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        _step(
                          '1',
                          'Watch',
                          'A grid of colored spheres appears for a few seconds. Memorize where each color sits.',
                          Icons.visibility_rounded,
                          AppColors.neonCyan,
                        ),
                        _step(
                          '2',
                          'Recall',
                          'The board is covered by question marks. Now it is your turn.',
                          Icons.psychology_rounded,
                          AppColors.neonPurple,
                        ),
                        _step(
                          '3',
                          'Restore',
                          'Pick a color from the palette, then tap the matching cell to place a sphere.',
                          Icons.touch_app_rounded,
                          AppColors.neonPink,
                        ),
                        _step(
                          '4',
                          'Score',
                          'Correct placements earn points. Fast, flawless runs award streak bonuses.',
                          Icons.emoji_events_rounded,
                          AppColors.neonCyan,
                        ),
                        _step(
                          '5',
                          'Progress',
                          'Every level adds more spheres, colors and speed. How long can your memory hold?',
                          Icons.trending_up_rounded,
                          AppColors.neonPurple,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _step(String n, String title, String body, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: NeonPanel(
        borderColor: color,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.15),
                border: Border.all(color: color.withValues(alpha: 0.7)),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$n. $title',
                    style: TextStyle(
                      color: color,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
