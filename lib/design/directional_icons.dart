import 'package:flutter/material.dart';

/// Arrows that follow the reading direction.
///
/// The Material arrow icons are themselves mirrored in RTL. Callers therefore
/// draw them with `textDirection: TextDirection.ltr` so the icon points the
/// way the name says: forward = with the text, back = against it.
IconData directionalForwardIcon(TextDirection direction) =>
    direction == TextDirection.rtl
        ? Icons.arrow_back_rounded
        : Icons.arrow_forward_rounded;

IconData directionalBackIcon(TextDirection direction) =>
    direction == TextDirection.rtl
        ? Icons.arrow_forward_rounded
        : Icons.arrow_back_rounded;

IconData directionalSkipIcon(TextDirection direction) =>
    direction == TextDirection.rtl
        ? Icons.skip_previous_rounded
        : Icons.skip_next_rounded;
