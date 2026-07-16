import 'package:flutter/material.dart';

import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/neon_widgets.dart';
import '../wire/trail_pulse.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late bool _sound;
  late bool _haptics;

  @override
  void initState() {
    super.initState();
    Trail.screen('settings');
    final s = StorageService.instance;
    _sound = s.soundOn;
    _haptics = s.hapticsOn;
  }

  @override
  Widget build(BuildContext context) {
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
                _header(context),
                const SizedBox(height: 16),
                NeonPanel(
                  child: Column(
                    children: [
                      _tile(
                        icon: Icons.volume_up_rounded,
                        title: 'Sound',
                        subtitle: 'Placeholder – no audio assets included',
                        value: _sound,
                        onChanged: (v) async {
                          setState(() => _sound = v);
                          await StorageService.instance.setSoundOn(v);
                        },
                      ),
                      const Divider(color: AppColors.panelBorder),
                      _tile(
                        icon: Icons.vibration_rounded,
                        title: 'Haptics',
                        subtitle: 'Vibration feedback for actions',
                        value: _haptics,
                        onChanged: (v) async {
                          setState(() => _haptics = v);
                          await StorageService.instance.setHapticsOn(v);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                NeonPanel(
                  child: Column(
                    children: [
                      _info('App', 'Chip Bounce'),
                      const Divider(color: AppColors.panelBorder),
                      _info('Version', '1.0.0'),
                      const Divider(color: AppColors.panelBorder),
                      _info('Bundle', 'com.chipbounce.chipbouncegame'),
                    ],
                  ),
                ),
                const Spacer(),
                NeonButton(
                  label: 'RESET PROGRESS',
                  icon: Icons.delete_forever_rounded,
                  color: AppColors.neonPink,
                  onTap: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final ok = await _confirmReset(context);
                    if (ok && mounted) {
                      await StorageService.instance.resetProgress();
                      if (!mounted) return;
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Progress reset'),
                          backgroundColor: AppColors.panel,
                        ),
                      );
                      setState(() {});
                    }
                  },
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.textPrimary),
        ),
        const SizedBox(width: 4),
        const Text(
          'SETTINGS',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.5,
          ),
        ),
      ],
    );
  }

  Widget _tile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      activeThumbColor: AppColors.neonCyan,
      inactiveThumbColor: AppColors.textDim,
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: AppColors.textDim, fontSize: 12),
      ),
      secondary: Icon(icon, color: AppColors.neonCyan),
      contentPadding: EdgeInsets.zero,
    );
  }

  Widget _info(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: AppColors.textDim, fontSize: 13)),
          Text(value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              )),
        ],
      ),
    );
  }
}

Future<bool> _confirmReset(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: AppColors.neonPink.withValues(alpha: 0.6),
          width: 1.2,
        ),
      ),
      title: const Text('Reset progress?',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          )),
      content: const Text(
        'All scores, streaks and levels will be cleared. This cannot be undone.',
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
          child: const Text('Reset',
              style: TextStyle(color: AppColors.neonPink)),
        ),
      ],
    ),
  );
  return result ?? false;
}
