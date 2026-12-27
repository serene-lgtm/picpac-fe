import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../shared/widgets/module_top_bar.dart';

/// The artwork fades into the existing checklist gradient below the horizon.
class ChecklistSunset extends StatelessWidget {
  const ChecklistSunset({super.key});

  // The nearest gull ends 176 SVG units left of the centered four-character title.
  static double _scale(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final fontSize = MediaQuery.textScalerOf(
      context,
    ).scale(moduleTopBarTitleStyle.fontSize!);
    final titleClearance = (2 * fontSize + 8) / 176;
    final designScale = width.clamp(360.0, 440.0) / 1200;
    return math.max(designScale, math.min(titleClearance, .44));
  }

  // Start the list at y=546 of the artwork, just below the last reflection.
  static double listPadding(BuildContext context) =>
      546 * _scale(context) - moduleTopBarHeight;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/common/checklist_sunset.svg',
      width: double.infinity,
      height: 660 * _scale(context),
      fit: BoxFit.cover,
      alignment: Alignment.topCenter,
      excludeFromSemantics: true,
    );
  }
}
