import 'package:flutter/material.dart';

import '../games/game_ui.dart';
import '../utils/result_share.dart';

/// زرّ مشاركة النتيجة كصورة PNG مع نص احتياطي.
class ShareResultButton extends StatefulWidget {
  const ShareResultButton({
    super.key,
    required this.game,
    required this.teams,
    required this.scores,
    this.winner,
    this.extra,
    this.label = 'شارك النتيجة',
    this.variant = BigButtonVariant.secondary,
    this.height,
  });

  final String game;
  final List<String> teams;
  final List<int> scores;
  final String? winner;
  final String? extra;
  final String label;
  final BigButtonVariant variant;
  final double? height;

  @override
  State<ShareResultButton> createState() => _ShareResultButtonState();
}

class _ShareResultButtonState extends State<ShareResultButton> {
  bool _sharing = false;

  Future<void> _share() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      await shareResultImage(
        context: context,
        game: widget.game,
        teams: widget.teams,
        scores: widget.scores,
        winner: widget.winner,
        extra: widget.extra,
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BigButton(
      label: widget.label,
      icon: Icons.share_rounded,
      variant: widget.variant,
      height: widget.height,
      isLoading: _sharing,
      onPressed: _share,
    );
  }
}
