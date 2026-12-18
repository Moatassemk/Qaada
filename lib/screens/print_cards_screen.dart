import 'dart:io';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../data/cards.dart';
import '../games/game_ui.dart';
import '../theme.dart';
import '../utils/print_cards.dart';
import '../widgets/fun_motion.dart';

/// وضع بلا تليفون: نختارو باكات ونولّدو ملف قابل للطباعة ولا PDF.
class PrintCardsScreen extends StatefulWidget {
  const PrintCardsScreen({super.key});

  @override
  State<PrintCardsScreen> createState() => _PrintCardsScreenState();
}

class _PrintCardsScreenState extends State<PrintCardsScreen> {
  final Set<String> _selected = {basicPack.id};
  bool _sharing = false;

  Future<void> _generate() async {
    if (_selected.isEmpty || _sharing) return;
    setState(() => _sharing = true);
    final packs = [
      for (final pack in curatedSetupPacks)
        if (_selected.contains(pack.id)) pack,
    ];
    final html = buildPrintableCardsHtml(packs, date: DateTime.now());
    var shared = false;
    try {
      final file = File(
        '${Directory.systemTemp.path}${Platform.pathSeparator}'
        'qaada_cards_${DateTime.now().millisecondsSinceEpoch}.html',
      );
      await file.writeAsString(html, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/html')],
          subject: 'قعدة — بطاقات للطباعة',
          text: 'بطاقات قعدة للطباعة: افتح الملف واطبعو ولا حوّلو PDF.',
        ),
      );
      shared = true;
    } on Object {
      shared = false;
    }
    if (!mounted) return;
    setState(() => _sharing = false);
    if (!shared) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ما تفتحتش المشاركة. عاود جرّب.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedPacks = curatedSetupPacks
        .where((pack) => _selected.contains(pack.id))
        .toList();
    final cards = selectedPacks.fold<int>(
      0,
      (sum, pack) => sum + pack.taboo.length + pack.charades.length,
    );
    return GamePage(
      title: 'بطاقات للطباعة',
      companionMood: QaadaChechiaCompanionMood.thinking,
      companionPhrase: 'العبو بلا تليفون!',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'اختار الباكات، ونولّدو ملف HTML قابل للطباعة ولا للتحويل لـ PDF.',
            style: AppType.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView(
              children: [
                for (final pack in curatedSetupPacks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: AppColors.surfaceRaised,
                      borderRadius: BorderRadius.circular(16),
                      child: CheckboxListTile(
                        value: _selected.contains(pack.id),
                        onChanged: (value) {
                          setState(() {
                            if (value == true) {
                              _selected.add(pack.id);
                            } else {
                              _selected.remove(pack.id);
                            }
                          });
                        },
                        activeColor: AppColors.primary,
                        title: Text(
                          pack.name,
                          style: AppType.bodyStrong.copyWith(
                            color: AppColors.onSurface,
                          ),
                        ),
                        subtitle: Text(
                          '${pack.taboo.length + pack.charades.length} بطاقة',
                          style: AppType.label.copyWith(
                            color: AppColors.onSurfaceMuted,
                          ),
                        ),
                        secondary: const Icon(
                          Icons.style_rounded,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'كان اخترت ${selectedPacks.length} باك: حتى 30 بطاقة من كل باك ($cards بطاقة متوفرة).',
            textAlign: TextAlign.center,
            style: AppType.label.copyWith(
              color: AppColors.onSurfaceMuted,
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 10),
          BigButton(
            label: 'ولّد البطاقات وشاركها',
            icon: Icons.print_rounded,
            isLoading: _sharing,
            onPressed: _selected.isEmpty ? null : _generate,
          ),
        ],
      ),
    );
  }
}
