import 'package:flutter/material.dart';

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
