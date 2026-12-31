import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class DraftPencil extends StatelessWidget {
  const DraftPencil({super.key});

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/common/draft_pencil.svg',
    width: 24,
    height: 24,
    excludeFromSemantics: true,
  );
}
