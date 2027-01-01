import 'package:flutter/material.dart';

import 'listing_style.dart';

/// Shared row geometry for the item library and checklists.
class ListingCard extends StatelessWidget {
  const ListingCard({
    super.key,
    required this.leading,
    required this.title,
    required this.caption,
    required this.onTap,
    this.surface = ListingStyle.surface,
    this.captionMaxLines,
    this.titleStyle,
    this.trailing,
  });

  static const leadingSize = 51.0;
  static const spacing = 9.0;

  final Widget leading;
  final String title;
  final String caption;
  final VoidCallback? onTap;
  final TextStyle? titleStyle;
  final Color surface;
  final int? captionMaxLines;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return Material(
      color: surface.withValues(alpha: .85),
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          child: Row(
            children: [
              SizedBox.square(dimension: leadingSize, child: leading),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: titleStyle ?? ListingStyle.title,
                    ),
                    if (caption.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        caption,
                        maxLines: captionMaxLines,
                        overflow: captionMaxLines == null
                            ? null
                            : TextOverflow.ellipsis,
                        style: ListingStyle.caption,
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}
