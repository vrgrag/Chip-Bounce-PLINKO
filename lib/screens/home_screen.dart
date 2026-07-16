import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../wire/trail_pulse.dart';
import '../widgets/neon_widgets.dart';
import 'game_screen.dart';
import 'settings_screen.dart';
import 'daily_screen.dart';
import 'how_to_play_screen.dart';
import 'webview_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    Trail.screen('menu');
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final s = StorageService.instance;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await _confirmExit(context);
        if (leave) {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.bgDeep,
        body: AnimatedNeonBackground(
          assetImage: 'assets/bg1_asset.webp',
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
              child: Column(
                children: [
                  _TopBar(bestScore: s.bestScore),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ConstrainedBox(
                              constraints:
                                  const BoxConstraints(maxHeight: 180),
                              child: Image.asset(
                                'assets/Game_Name.webp',
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => const Text(
                                  'CHIP BOUNCE',
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 34,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 3,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Memorize. Focus. Restore.',
                              style: TextStyle(
                                color: AppColors.textDim,
                                fontSize: 14,
                                letterSpacing: 1.4,
                              ),
                            ),
                            const SizedBox(height: 28),
                            _StatsRow(),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  NeonButton(
                    label: 'PLAY',
                    icon: Icons.play_arrow_rounded,
                    color: AppColors.neonCyan,
                    height: 64,
                    onTap: () => _open(const GameScreen()),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: NeonButton(
                          label: 'DAILY',
                          icon: Icons.event_available_rounded,
                          color: AppColors.neonPink,
                          onTap: () => _open(const DailyScreen()),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: NeonButton(
                          label: 'HOW TO',
                          icon: Icons.help_outline_rounded,
                          color: AppColors.neonPurple,
                          onTap: () => _open(const HowToPlayScreen()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: NeonButton(
                          label: 'SETTINGS',
                          icon: Icons.settings_rounded,
                          color: AppColors.neonPurple,
                          onTap: () => _open(const SettingsScreen())
                              .then((_) => setState(() {})),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: NeonButton(
                          label: 'PRIVACY',
                          icon: Icons.shield_outlined,
                          color: AppColors.neonCyan,
                          onTap: () => _open(
                            const WebPageScreen(
                              title: 'Privacy Policy',
                              url:
                                  'https://chipbounnce.com/privacy-policy.html',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  NeonButton(
                    label: 'SUPPORT',
                    icon: Icons.support_agent_rounded,
                    color: AppColors.neonPink,
                    onTap: () => _open(
                      const WebPageScreen(
                        title: 'Support',
                        url: 'https://chipbounnce.com/support.html',
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _open(Widget screen) {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => screen),
    );
  }
}

class _TopBar extends StatelessWidget {
  final int bestScore;
  const _TopBar({required this.bestScore});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        NeonPanel(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          borderColor: AppColors.neonCyan,
          child: Row(
            children: [
              const Icon(Icons.emoji_events_rounded,
                  color: AppColors.neonCyan, size: 18),
              const SizedBox(width: 6),
              Text(
                'Best  $bestScore',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
        ),
        NeonPanel(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          borderColor: AppColors.neonPurple,
          child: Row(
            children: const [
              Icon(Icons.stars_rounded,
                  color: AppColors.neonPurple, size: 18),
              SizedBox(width: 6),
              Text(
                'v1.0',
                style: TextStyle(
                  color: AppColors.textDim,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatsRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = StorageService.instance;
    Widget stat(String label, String value, Color color, IconData icon) {
      return Expanded(
        child: NeonPanel(
          borderColor: color,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textDim,
                  fontSize: 11,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        stat('LEVEL', '${s.maxLevel}', AppColors.neonCyan,
            Icons.trending_up_rounded),
        const SizedBox(width: 10),
        stat('STREAK', '${s.bestStreak}', AppColors.neonPink,
            Icons.local_fire_department_rounded),
        const SizedBox(width: 10),
        stat('SOLVED', '${s.solvedTotal}', AppColors.neonPurple,
            Icons.grid_view_rounded),
      ],
    );
  }
}

Future<bool> _confirmExit(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: AppColors.neonPurple.withValues(alpha: 0.6),
          width: 1.2,
        ),
      ),
      title: const Text(
        'Exit game?',
        style: TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: const Text(
        'Are you sure you want to close Chip Bounce?',
        style: TextStyle(color: AppColors.textDim),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel',
              style: TextStyle(color: AppColors.neonCyan)),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Exit',
              style: TextStyle(color: AppColors.neonPink)),
        ),
      ],
    ),
  );
  return result ?? false;
}
