import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/neon_widgets.dart';
import 'home_screen.dart';

/// Splash screen that runs the real initialisation flow and drives the
/// progress bar with actual work rather than a fake timer.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  double _progress = 0;
  bool _completed = false;

  static const List<String> _assetsToWarm = [
    'assets/bg1_asset.webp',
    'assets/bg2_asset.webp',
    'assets/bg3_asset.webp',
    'assets/circular_socket_asset.webp',
    'assets/circular_socket_designed_as_an_active_highlighted_asset.webp',
    'assets/collection_spheres_asset.webp',
    'assets/effects_asset.webp',
    'assets/Game_Name.webp',
    'assets/glass_platform_asset.webp',
    'assets/Horizontal_Loading_Screen.webp',
    'assets/Vertical_Loading_Screen.webp',
    'assets/question_asset.webp',
    'assets/selection_ring_for_a_memory_asset.webp',
    'assets/Icon.png',
  ];

  @override
  void initState() {
    super.initState();
    // Splash is the only screen allowed in landscape, so keep all
    // orientations enabled here and lock to portrait when leaving.
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    WidgetsBinding.instance.addPostFrameCallback((_) => _runBoot());
  }

  Future<void> _runBoot() async {
    final steps = <Future<void> Function()>[
      () async {
        // Ensure storage backend is ready.
        await StorageService.init();
      },
      () async {
        // Give the framework a chance to draw the first frame.
        await WidgetsBinding.instance.endOfFrame;
      },
      // A step per asset warm-up so the bar advances in step with work.
      for (final a in _assetsToWarm)
        () async {
          try {
            await _precache(a);
          } catch (_) {
            // Missing asset should not crash the splash – it will simply
            // be handled at draw time by an errorBuilder later.
          }
        },
      () async {
        // Tiny settle time so users register the completed bar.
        await Future.delayed(const Duration(milliseconds: 220));
      },
    ];

    final total = steps.length;
    for (var i = 0; i < total; i++) {
      await steps[i]();
      if (!mounted) return;
      setState(() {
        _progress = (i + 1) / total;
      });
    }

    if (!mounted) return;
    setState(() => _completed = true);

    // Lock to portrait for the rest of the app.
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    if (!mounted) return;
    unawaited(Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, animation, _) => FadeTransition(
          opacity: animation,
          child: const HomeScreen(),
        ),
      ),
    ));
  }

  Future<void> _precache(String asset) async {
    if (!mounted) return;
    await precacheImage(AssetImage(asset), context);
  }

  @override
  Widget build(BuildContext context) {
    final orientation = MediaQuery.of(context).orientation;
    final isPortrait = orientation == Orientation.portrait;
    final splashAsset = isPortrait
        ? 'assets/Vertical_Loading_Screen.webp'
        : 'assets/Horizontal_Loading_Screen.webp';

    return Scaffold(
      backgroundColor: AppColors.bgDeep,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            splashAsset,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              decoration: const BoxDecoration(gradient: AppColors.bgGradient),
            ),
          ),
          // Slight dark scrim so the progress UI reads over any background.
          Container(color: Colors.black.withValues(alpha: 0.35)),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isPortrait ? 32 : 80,
                vertical: 24,
              ),
              child: isPortrait ? _buildPortrait() : _buildLandscape(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPortrait() {
    return Column(
      children: [
        const Spacer(),
        _progressSection(),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildLandscape() {
    return Column(
      children: [
        const Spacer(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          child: _progressSection(),
        ),
      ],
    );
  }

  Widget _progressSection() {
    final percent = (_progress * 100).clamp(0, 100).toStringAsFixed(0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ProgressBar(value: _progress),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const LoadingDotsText(),
            Text(
              _completed ? 'Ready' : '$percent%',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final double value;
  const _ProgressBar({required this.value});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Container(
          height: 22,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.neonPurple.withValues(alpha: 0.7),
              width: 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.neonPurple.withValues(alpha: 0.35),
                blurRadius: 16,
              ),
            ],
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(3),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    alignment: Alignment.centerLeft,
                    width:
                        (constraints.maxWidth - 6) * value.clamp(0.0, 1.0),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.neonCyan,
                          AppColors.neonPurple,
                          AppColors.neonPink,
                        ],
                      ),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
