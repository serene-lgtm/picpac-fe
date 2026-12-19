import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Shared empty-list layout; topInset compensates for optional category tabs.
class ModuleEmptyState extends StatelessWidget {
  const ModuleEmptyState({
    super.key,
    required this.message,
    required this.semanticLabel,
    this.topInset = 0,
    this.action,
  });

  final String message;
  final String semanticLabel;
  final double topInset;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final topPadding = action == null
        ? (size.height * .22).clamp(24, 180)
        : (size.height * .32 - 136).clamp(0, 160);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        28,
        (topPadding - topInset).clamp(action == null ? 0 : 12, 180),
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
            height: action == null
                ? 250
                : (size.height * .32 - 32).clamp(100, 240),
            fit: BoxFit.contain,
            semanticsLabel: semanticLabel,
          ),
        ),
        if (action != null) ...[
          const SizedBox(height: 16),
          Center(child: action),
        ],
      ],
    );
  }
}
