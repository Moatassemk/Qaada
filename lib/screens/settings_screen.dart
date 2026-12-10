import 'package:flutter/material.dart';

import '../data/card_history.dart';
import '../settings.dart';
import '../theme.dart';
import 'onboarding_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) {
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const _SectionTitle('الصوت والاهتزاز'),
                SwitchListTile(
                  title: const Text(
                    'الصوت',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: const Text('نقرات آخر 5 ثواني وكي يخلص الوقت.'),
                  value: settings.sound,
                  onChanged: settings.setSound,
                ),
                SwitchListTile(
                  title: const Text(
                    'الاهتزاز',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: const Text('اهتزاز خفيف مع كل كارت.'),
                  value: settings.haptics,
                  onChanged: settings.setHaptics,
                ),
                const SizedBox(height: 12),
                const _SectionTitle('الكروت'),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.restart_alt_rounded),
                  title: const Text(
                    'امسح الكروت المستعملة',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: const Text(
                    'ترجّع كل الكروت للبداية. اللعبة ما تعاودش كارت شفتو قبل.',
                  ),
                  onTap: () => _confirmClear(context),
                ),
                const Divider(height: 32),
                const _SectionTitle('الشرح'),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.school_rounded),
                  title: const Text(
                    'شوف الشرح من الأوّل',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const OnboardingScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'قعدة 0.1.0 — خط Tajawal وLalezar بترخيص OFL.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.black38),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('نمسحو الكروت المستعملة؟'),
        content: const Text('من بعد، الكروت اللي شفتها تنجّم ترجع من جديد.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('لا'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('إيه، امسح'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await CardHistory.clear();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تمحى تاريخ الكروت.')),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'Lalezar',
          fontSize: 24,
          color: AppColors.ink,
        ),
      ),
    );
  }
}
