import 'dart:typed_data';

import '../flutter_material.dart';
import 'package:share_plus/share_plus.dart';

import '../data/cards.dart';
import '../models.dart';
import '../theme.dart';
import '../utils/printable_cards.dart';
import '../widgets/animated_background.dart';
import '../games/game_ui.dart';

/// للاختبارات: بديل على مشاركة PDF.
Future<void> Function(String path, Uint8List bytes)? debugPdfSharer;

class PrintCardsScreen extends StatefulWidget {
  const PrintCardsScreen({super.key});

  @override
  State<PrintCardsScreen> createState() => _PrintCardsScreenState();
}

class _PrintCardsScreenState extends State<PrintCardsScreen> {
  final Set<String> _packIds = {'basic'};
  int _kind = 0; // 0 خلط، 1 ما تقولهاش، 2 مثّل
  int _pages = 1;
  bool _busy = false;

  static const _pageOptions = [1, 2, 3];
  static const _pageTitles = 'بطاقات قعدة للطبع';

  List<CardPack> get _selectedPacks => [
        for (final pack in curatedSetupPacks)
          if (_packIds.contains(pack.id)) pack,
      ];

  List<PrintableCard> _cards() => selectPrintableCards(
        packs: _selectedPacks,
        kind: _kind,
        count: _pages * 9,
      );

  Future<void> _generateAndShare() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final cards = _cards();
      final bytes = await buildPrintableCardsPdf(cards, title: _pageTitles);
      final debug = debugPdfSharer;
      if (debug != null) {
        await debug('qaada_cards.pdf', bytes);
      } else {
        await SharePlus.instance.share(
          ShareParams(
            subject: _pageTitles,
            text: 'بطاقات قعدة للطبع — ${cards.length} بطاقة (A4).',
            files: [
              XFile.fromData(
                bytes,
                mimeType: 'application/pdf',
                name: 'qaada_cards.pdf',
              ),
            ],
          ),
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تولّد PDF فيه ${cards.length} بطاقة فـ ${(_pages)} صفحة. '
            'اطبعو ولا ابعثو على واتساب.',
          ),
        ),
      );
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذّر توليد PDF. حاول من جديد.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cards = _cards();
    return Scaffold(
      appBar: AppBar(title: const Text('وضع بلا تليفون')),
      body: AnimatedBackground(
        gradient: AppGradients.surface,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'بطاقات للطبع على A4',
                  style: AppType.sectionTitle.copyWith(
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: AppSpace.xs),
                Text(
                  'كل صفحة فيها 9 بطاقات مع خطوط القصّ. تولّد PDF، اطبعو، '
                  'واقصّو البطاقات باش تلعبو بلا ما تستعملو التليفون.',
                  style: AppType.bodySmall.copyWith(
                    color: AppColors.onSurfaceMuted,
                  ),
                ),
                const SizedBox(height: AppSpace.lg),
                _SectionLabel('نوع الكروت'),
                Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.sm,
                  children: [
                    for (final (value, label) in const [
                      (0, 'خلط'),
                      (1, 'ما تقولهاش'),
                      (2, 'مثّل'),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        selected: _kind == value,
                        onSelected: (_) => setState(() => _kind = value),
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.surfaceRaised,
                        labelStyle: AppType.label.copyWith(
                          color: _kind == value
                              ? AppColors.onPrimary
                              : AppColors.onSurface,
                          fontWeight: FontWeight.w800,
                        ),
                        showCheckmark: false,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.lg),
                _SectionLabel('شحال صفحة؟'),
                Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.sm,
                  children: [
                    for (final pages in _pageOptions)
                      ChoiceChip(
                        label: Text('$pages صفحة • ${pages * 9} بطاقة'),
                        selected: _pages == pages,
                        onSelected: (_) => setState(() => _pages = pages),
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.surfaceRaised,
                        labelStyle: AppType.label.copyWith(
                          color: _pages == pages
                              ? AppColors.onPrimary
                              : AppColors.onSurface,
                          fontWeight: FontWeight.w800,
                        ),
                        showCheckmark: false,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.lg),
                _SectionLabel('منين نجيبو الكلمات؟'),
                Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.sm,
                  children: [
                    for (final pack in curatedSetupPacks)
                      FilterChip(
                        label: Text(pack.name),
                        selected: _packIds.contains(pack.id),
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _packIds.add(pack.id);
                            } else if (_packIds.length > 1) {
                              _packIds.remove(pack.id);
                            }
                          });
                        },
                        selectedColor: AppColors.primary.withValues(alpha: 0.2),
                        backgroundColor: AppColors.surfaceRaised,
                        labelStyle: AppType.label.copyWith(
                          color: AppColors.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                        checkmarkColor: AppColors.primary,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.lg),
                Container(
                  padding: const EdgeInsets.all(AppSpace.md),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceRaised,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: AppColors.outline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'معاينة ${cards.length} بطاقة',
                        style: AppType.bodyStrong.copyWith(
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: AppSpace.xs),
                      for (final card in cards.take(4))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '• ${card.title}'
                            '${card.forbidden.isEmpty ? '' : ' — ممنوع: '
                                '${card.forbidden.join('، ')}'}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.label.copyWith(
                              color: AppColors.onSurfaceMuted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.lg),
                BigButton(
                  key: const ValueKey('generate-print-pdf'),
                  label: _busy ? 'نولّد PDF...' : 'ولّد PDF وشارك',
                  variant: BigButtonVariant.gold,
                  icon: Icons.picture_as_pdf_rounded,
                  iconPosition: IconPosition.start,
                  onPressed: _busy ? null : _generateAndShare,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.sm),
      child: Text(
        label,
        style: AppType.bodyStrong.copyWith(color: AppColors.primary),
      ),
    );
  }
}
