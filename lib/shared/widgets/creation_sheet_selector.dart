import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/typography.dart';

class RequiredLabel extends StatelessWidget {
  const RequiredLabel(this.text, {super.key, required this.style});
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: text,
        children: [
          TextSpan(
            text: ' *',
            style: PicpacTypography.label.copyWith(
              color: const Color(0xFFF7418F),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
      style: style,
      semanticsLabel: '$text，必填',
    );
  }
}

class CreationSheetSelector extends StatelessWidget {
  const CreationSheetSelector({
    super.key,
    required this.iconAsset,
    required this.label,
    required this.onTap,
    this.requiredHint = false,
    this.error,
  });

  final String iconAsset;
  final String label;
  final VoidCallback? onTap;
  final bool requiredHint;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final style = PicpacTypography.action.copyWith(color: PicpacTypography.ink);
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              SvgPicture.asset(iconAsset, width: 30, height: 30),
              const SizedBox(width: 12),
              Expanded(
                child: requiredHint
                    ? RequiredLabel(label, style: style)
                    : Text(
                        label,
                        style: style,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
              ),
            ],
          ),
          if (error != null)
            Text(
              error!,
              style: PicpacTypography.caption.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
        ],
      ),
    );
    if (onTap == null) return content;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: content,
      ),
    );
  }
}
