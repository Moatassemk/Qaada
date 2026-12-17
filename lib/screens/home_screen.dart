import 'package:flutter/material.dart';

import '../design/brand/interactive_qaada_chechia.dart';
import '../design/brand/qaada_logo.dart';
import '../games/game_ui.dart';
import '../games/games_hub_screen.dart';
import '../online/loup_online_screen.dart';
import '../online/online_game_screen.dart';
import '../quick_party/quick_party_screen.dart';
import '../theme.dart';
import '../utils/animations.dart';
import '../widgets/animated_background.dart';
import '../widgets/fun_motion.dart';
import '../widgets/staggered_list.dart';
import 'settings_screen.dart';

/// Home exactly in the approved mockup's language: warm cream ground,
/// blue arch header with the greeting and the living mascot, glossy gold
/// «قعدة سريعة» + blue «العب أونلاين» pills, colourful game cards and a
/// bottom navigation bar.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: AnimatedBackground(
        gradient: AppGradients.surface,
        child: SafeArea(
          bottom: false,
          child: _HomeContent(),
        ),
      ),
      bottomNavigationBar: const _HomeBottomNav(),
    );
  }
}

void _openOnlinePicker(BuildContext context) async {
  final loup = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: AppColors.surfaceRaised,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'شنوة نلعبو أونلاين؟',
              textAlign: TextAlign.center,
              style: AppType.sectionTitle.copyWith(color: AppColors.onSurface),
            ),
            const SizedBox(height: AppSpace.md),
            ListTile(
              leading: const Icon(Icons.nights_stay_rounded,
                  color: AppColors.danger, size: 30),
              title: const Text('ذيب في الحومة — أونلاين'),
              subtitle: const Text('الذياب، الشوّافة، الحكيمة، والبقية.'),
              onTap: () => Navigator.pop(sheetContext, true),
            ),
            ListTile(
              leading: const Icon(Icons.theater_comedy_rounded,
                  color: AppColors.primary, size: 30),
              title: const Text('شكون ما يعرفش؟ — أونلاين'),
              subtitle: const Text('الكل يعرف الكلمة إلا واحد.'),
              onTap: () => Navigator.pop(sheetContext, false),
            ),
          ],
        ),
      ),
    ),
  );
  if (loup == null || !context.mounted) return;
  Navigator.of(context).push(
    QaadaPageRoute<void>(
      builder: (_) =>
          loup ? const LoupOnlineScreen() : const OnlineGameScreen(),
    ),
  );
}

class _HomeBottomNav extends StatelessWidget {
  const _HomeBottomNav();

  @override
  Widget build(BuildContext context) {
    Widget item(IconData icon, String label, bool active, VoidCallback? onTap) {
      final color = active ? AppColors.primary : AppColors.onSurfaceMuted;
      return Expanded(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: color, size: 26),
                const SizedBox(height: 2),
                Text(label,
                    style: AppType.label.copyWith(
                        color: color,
                        fontWeight:
                            active ? FontWeight.w900 : FontWeight.w700)),
                if (active)
                  Container(
                    margin: const EdgeInsets.only(top: 3),
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                        color: AppColors.accentGold, shape: BoxShape.circle),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceRaised,
          border: Border(top: BorderSide(color: AppColors.outline)),
          boxShadow: [
            BoxShadow(
                color: AppColors.primaryDeep.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, -4)),
          ],
        ),
        child: Row(
          children: [
            item(Icons.home_rounded, 'الرئيسية', true, null),
            item(
                Icons.sports_esports_rounded,
                'الألعاب',
                false,
                () => Navigator.of(context).push(QaadaPageRoute<void>(
                    builder: (_) => const GamesHubScreen()))),
            item(Icons.people_rounded, 'صحابي', false,
                () => _openOnlinePicker(context)),
            item(
                Icons.settings_rounded,
                'الإعدادات',
                false,
                () => Navigator.of(context).push(QaadaPageRoute<void>(
                    builder: (_) => const SettingsScreen()))),
          ],
        ),
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent();

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.25,
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpace.lg, AppSpace.md, AppSpace.lg, AppSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const StaggeredItem(index: 0, child: _GreetingHeader()),
            const SizedBox(height: AppSpace.lg),
            StaggeredItem(
              index: 1,
              child: _GlossyPill(
                label: 'قعدة سريعة',
                icon: Icons.bolt_rounded,
                gradient: AppGradients.gold,
                foreground: AppColors.onAccentGold,
                onPressed: () => Navigator.of(context).push(
                  QaadaPageRoute<void>(
                      builder: (_) => const QuickPartyScreen()),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.md),
            StaggeredItem(
              index: 2,
              child: _GlossyPill(
                label: 'العب أونلاين',
                icon: Icons.people_rounded,
                gradient: const LinearGradient(
                  colors: [Color(0xFF1D63E8), AppColors.primary],
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                ),
                foreground: AppColors.onPrimary,
                onPressed: () => _openOnlinePicker(context),
              ),
            ),
            const SizedBox(height: AppSpace.xl),
            StaggeredItem(
              index: 3,
              child: Row(
                children: [
                  Text('الألعاب',
                      style: AppType.sectionTitle
                          .copyWith(color: AppColors.primaryDeep)),
                  const SizedBox(width: AppSpace.sm),
                  const Icon(Icons.auto_awesome_rounded,
                      color: AppColors.accentGold, size: 20),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      QaadaPageRoute<void>(
                          builder: (_) => const GamesHubScreen()),
                    ),
                    child: const Text('ابدا اللعب'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            const StaggeredItem(index: 4, child: _FeaturedGames()),
            const SizedBox(height: AppSpace.lg),
            StaggeredItem(
              index: 5,
              child: OutlinedButton.icon(
                onPressed: () => showQaadaBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: AppColors.transparent,
                  builder: (_) => const _RulesSheet(),
                ),
                icon: const Icon(Icons.menu_book_rounded),
                label: const Text('كيفاش نلعبو؟'),
              ),
            ),
            const SizedBox(height: AppSpace.md),
            const StaggeredItem(
              index: 6,
              child: DeveloperCredit(compact: true, onDark: false),
            ),
          ],
        ),
      ),
    );
  }
}

/// Blue arch header: greeting on one side, the living mascot large on
/// the other — close to the mockup, where the mascot fills the header
/// instead of sitting small in an arch window amid empty blue.
class _GreetingHeader extends StatelessWidget {
  const _GreetingHeader();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Mascot takes ~58% of the header width (mockup proportion),
        // clamped so 360px screens and large text never overflow.
        final mascotSize = (constraints.maxWidth * 0.58).clamp(190.0, 240.0);
        return Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1D63E8), AppColors.primary],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(120),
              bottom: Radius.circular(AppRadius.lg),
            ),
            boxShadow: AppShadows.colored(AppColors.primary),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              // Zellij stars + jasmine sparkle so no blue sits empty.
              const PositionedDirectional(
                top: 14,
                start: 18,
                child: Icon(Icons.auto_awesome_rounded,
                    color: AppColors.accentGold, size: 20),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpace.lg, AppSpace.md, AppSpace.xs, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: AppSpace.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('أهلا بيك!',
                                style: AppType.headline.copyWith(
                                    color: AppColors.onPrimary, fontSize: 36)),
                            const SizedBox(height: AppSpace.xs),
                            Text('جاهز للقعدة؟',
                                style: AppType.bodyStrong
                                    .copyWith(color: AppColors.onPrimary)),
                            const SizedBox(height: AppSpace.sm),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color:
                                    AppColors.onPrimary.withValues(alpha: 0.16),
                                borderRadius:
                                    BorderRadius.circular(AppRadius.pill),
                              ),
                              child: Text('لمة • لعب • ضحك',
                                  style: AppType.label.copyWith(
                                      color: AppColors.accentGold,
                                      fontWeight: FontWeight.w900)),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // The mascot is alive and large: tap talks, double-tap
                    // spins, long-press shh, drag tilts — exactly as before.
                    InteractiveQaadaChechia(size: mascotSize),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GlossyPill extends StatelessWidget {
  const _GlossyPill({
    required this.label,
    required this.icon,
    required this.gradient,
    required this.foreground,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Gradient gradient;
  final Color foreground;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return QaadaPressable(
      haptic: true,
      child: Material(
        color: AppColors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                  color: AppColors.surfaceRaised.withValues(alpha: 0.65),
                  width: 1.2),
              boxShadow: [
                BoxShadow(
                    color: AppColors.primaryDeep.withValues(alpha: 0.25),
                    blurRadius: 14,
                    offset: const Offset(0, 6)),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceRaised.withValues(alpha: 0.9),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: AppColors.primaryDeep, size: 24),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Text(label,
                      style: AppType.sectionTitle
                          .copyWith(color: foreground, fontSize: 24)),
                ),
                Icon(
                  directionalForwardIcon(Directionality.of(context)),
                  color: foreground,
                  textDirection: TextDirection.ltr,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The mockup's colourful 2×2 game cards.
class _FeaturedGames extends StatelessWidget {
  const _FeaturedGames();

  static const _picks = <(String, Color)>[
    ('ما تقولهاش', AppColors.harissaBright),
    ('مثّل', AppColors.primary),
    ('شكون ما يعرفش؟', AppColors.success),
    ('ذيب في الحومة', AppColors.accentGold),
  ];

  @override
  Widget build(BuildContext context) {
    final all = [for (final c in hubCategories) ...c.games];
    HubGame? byTitle(String t) {
      for (final g in all) {
        if (g.title == t) return g;
      }
      return null;
    }

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: AppSpace.md,
      crossAxisSpacing: AppSpace.md,
      childAspectRatio: 0.84,
      children: [
        for (final (title, color) in _picks)
          if (byTitle(title) case final game?)
            _GameCard(game: game, color: color),
      ],
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({required this.game, required this.color});

  final HubGame game;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final onColor = color == AppColors.accentGold
        ? AppColors.onAccentGold
        : AppColors.onPrimary;
    return QaadaPressable(
      haptic: true,
      child: Material(
        color: AppColors.transparent,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            QaadaPageRoute<void>(builder: (_) => game.build()),
          ),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Container(
            padding: const EdgeInsets.all(AppSpace.md),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  color,
                  Color.lerp(color, AppColors.primaryDeep, 0.28)!
                ],
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
              ),
              borderRadius: BorderRadius.circular(AppRadius.lg),
              boxShadow: AppShadows.colored(color),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (game.featured)
                      const Icon(Icons.star_rounded,
                          color: AppColors.accentGold, size: 22),
                    const Spacer(),
                    Icon(game.icon, color: onColor, size: 40),
                  ],
                ),
                const Spacer(),
                Text(game.title,
                    style: AppType.sectionTitle
                        .copyWith(color: onColor, fontSize: 22)),
                const SizedBox(height: 4),
                Flexible(
                  child: Text(game.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.bodySmall.copyWith(
                          color: onColor.withValues(alpha: 0.92),
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RulesSheet extends StatelessWidget {
  const _RulesSheet();

  static const List<(String, String, IconData, Color)> _steps = [
    (
      'اشرح',
      'اشرح الكلمة لفريقك من غير ما تقول الكلمات الممنوعة، '
          'ولا الكلمة نفسها ولا جزء منها.',
      Icons.record_voice_over_rounded,
      AppColors.cardTaboo,
    ),
    (
      'خمّن',
      'مثّل الموقف من غير ما تحكي حتّى كلمة، وفريقك يخمّن.',
      Icons.theater_comedy_rounded,
      AppColors.accentGold,
    ),
    (
      'لمّ النقاط',
      'صحيح يزيد نقطة. فوّت ينقّص نقطة. قالها ينقّص نقطة. '
          'النقاط ما تهبطش تحت 0.',
      Icons.emoji_events_rounded,
      AppColors.success,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.lg),
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.xl,
              AppSpace.md,
              AppSpace.xl,
              AppSpace.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.outlineStrong,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.lg),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpace.md),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: const Icon(
                        Icons.menu_book_rounded,
                        color: AppColors.onPrimary,
                        size: AppIconSize.md,
                      ),
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: Text(
                        'كيفاش نلعبو؟',
                        style: AppType.headline.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.md),
                for (var index = 0; index < _steps.length; index++)
                  _RuleStep(
                    number: index + 1,
                    title: _steps[index].$1,
                    body: _steps[index].$2,
                    icon: _steps[index].$3,
                    color: _steps[index].$4,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RuleStep extends StatelessWidget {
  const _RuleStep({
    required this.number,
    required this.title,
    required this.body,
    required this.icon,
    required this.color,
  });

  final int number;
  final String title;
  final String body;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.md),
      child: PaperCard(
        entranceIndex: number,
        padding: const EdgeInsets.all(AppSpace.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(icon, color: color, size: AppIconSize.md),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$number. $title',
                    style: AppType.bodyStrong.copyWith(color: color),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    body,
                    style: AppType.body.copyWith(color: AppColors.onSurface),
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
