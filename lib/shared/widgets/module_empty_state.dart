import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Shared empty-list layout; topInset compensates for optional category tabs.
class ModuleEmptyState extends StatelessWidget {
  const ModuleEmptyState({
    super.key,
    required this.message,
    required this.semanticLabel,
    this.topInset = 0,
  });

  final String message;
  final String semanticLabel;
  final double topInset;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        28,
        ((size.height * .22).clamp(24, 180) - topInset).clamp(0, 180),
        28,
        132,
      ),
      children: [
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Center(
          child: SvgPicture.asset(
            'assets/common/empty.svg',
            width: (size.width - 56).clamp(0, 300),
            height: 250,
            fit: BoxFit.contain,
            semanticsLabel: semanticLabel,
          ),
        ),
      ],
    );
  }
}
