import 'dart:async';

import 'package:flutter/material.dart';

void persistSetting(
  BuildContext context,
  Future<void> Function() update,
) {
  unawaited(_persistSetting(context, update));
}

Future<void> _persistSetting(
  BuildContext context,
  Future<void> Function() update,
) async {
  try {
    await update();
  } on Exception catch (error, stackTrace) {
    debugPrint('Unable to save player setting: $error');
    debugPrintStack(stackTrace: stackTrace);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تعذّر حفظ الإعداد. حاول من جديد.')),
    );
  }
}
