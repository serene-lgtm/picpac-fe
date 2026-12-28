import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../app/typography.dart';
import '../../data/item.dart';
import 'item_icon_image.dart';

class ItemImageFrame extends StatefulWidget {
  const ItemImageFrame({
    super.key,
    required this.item,
    required this.size,
    required this.iconSize,
    this.borderRadius = 16,
    this.tiled = false,
  });

  final Item item;
  final double size;
  final double iconSize;
  final double borderRadius;
  final bool tiled;

  @override
  State<ItemImageFrame> createState() => _ItemImageFrameState();
}

class _ItemImageFrameState extends State<ItemImageFrame> {
  var _failedUrlCount = 0;

  @override
  void didUpdateWidget(covariant ItemImageFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.avatarUrls.join('\n') !=
        widget.item.avatarUrls.join('\n')) {
      _failedUrlCount = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final imageUrls = widget.item.avatarUrls;
    final imageUrl = _failedUrlCount < imageUrls.length
        ? imageUrls[_failedUrlCount]
        : '';
    final fallback = DefaultItemCover(
      iconSize: widget.tiled ? widget.size : widget.iconSize,
      tiled: widget.tiled,
    );
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: imageUrl.isEmpty
            ? fallback
            : imageUrl == widget.item.iconUrl
            ? _icon(imageUrl)
            : Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  if (kDebugMode) {
                    debugPrint(
                      '[picpac.item.image] failed url=$imageUrl error=$error',
                    );
                  }
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted && _failedUrlCount < imageUrls.length) {
                      setState(() => _failedUrlCount += 1);
                    }
                  });
                  return fallback;
                },
              ),
      ),
    );
  }

  Widget _icon(String imageUrl) {
    if (widget.tiled) {
      return ItemIconImage(url: imageUrl, size: widget.size, tiled: true);
    }
    return ColoredBox(
      color: itemIconBackground,
      child: Center(
        child: ItemIconImage(url: imageUrl, size: widget.size * .72),
      ),
    );
  }
}

class AppItemTile extends StatelessWidget {
  const AppItemTile({
    super.key,
    this.item,
    required this.title,
    this.description = '',
    this.onTap,
    this.leading,
    this.trailing,
    this.disabled = false,
    this.checked = false,
    this.backgroundColor = const Color(0xCDEAF7F1),
    this.border,
    this.borderRadius = 8,
    this.height = 72,
    this.padding = const EdgeInsets.fromLTRB(20, 6, 14, 6),
    this.imageSize = 64,
    this.iconSize = 44,
    this.imageGap = 12,
    this.showCategory = true,
  });

  final Item? item;
  final String title;
  final String description;
  final VoidCallback? onTap;
  final Widget? leading;
  final Widget? trailing;
  final bool disabled;
  final bool checked;
  final Color backgroundColor;
  final BoxBorder? border;
  final double borderRadius;
  final double height;
  final EdgeInsetsGeometry padding;
  final double imageSize;
  final double iconSize;
  final double imageGap;
  final bool showCategory;

  @override
  Widget build(BuildContext context) {
    final categoryName = item?.categoryName ?? '';
    final secondary = showCategory && categoryName.isNotEmpty
        ? ItemCategoryPill(label: categoryName, compact: true)
        : description.trim().isEmpty
        ? null
        : Text(
            description,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: PicpacTypography.caption,
          );

    return InkWell(
      onTap: disabled ? null : onTap,
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        constraints: BoxConstraints(minHeight: height),
        padding: padding,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(borderRadius),
          border: border,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            // Keep the original thumbnail bounds as large text grows the row.
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight:
                    height -
                    padding.vertical -
                    (border?.dimensions.vertical ?? 0),
              ),
              child: item == null
                  ? SizedBox(
                      width: imageSize,
                      height: imageSize,
                      child: DefaultItemCover(iconSize: iconSize),
                    )
                  : ItemImageFrame(
                      item: item!,
                      size: imageSize,
                      iconSize: iconSize,
                      borderRadius: 8,
                    ),
            ),
            SizedBox(width: imageGap),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PicpacTypography.listTitle.copyWith(
                      color: disabled
                          ? PicpacTypography.muted
                          : checked
                          ? const Color(0xFF65716F)
                          : PicpacTypography.ink,
                      decoration: checked ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  if (secondary != null) ...[
                    const SizedBox(height: 4),
                    secondary,
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ],
        ),
      ),
    );
  }
}

class ItemSelectionCircle extends StatelessWidget {
  const ItemSelectionCircle({
    super.key,
    required this.selected,
    this.locked = false,
    this.onTap,
    this.selectedColor = const Color(0xFF48B8B4),
    this.lockedColor = const Color(0xFFB8DCD9),
  });

  final bool selected;
  final bool locked;
  final VoidCallback? onTap;
  final Color selectedColor;
  final Color lockedColor;

  @override
  Widget build(BuildContext context) {
    final circle = selected
        ? CircleAvatar(
            radius: 12,
            backgroundColor: locked ? lockedColor : selectedColor,
            child: const Icon(
              Icons.check_rounded,
              color: Colors.white,
              size: 18,
            ),
          )
        : Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFC8C8D0), width: 1.4),
            ),
          );
    if (onTap == null || locked) return circle;
    return GestureDetector(onTap: onTap, child: circle);
  }
}

class ItemErrorState extends StatelessWidget {
  const ItemErrorState({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset('assets/common/empty.svg', height: 96),
            const SizedBox(height: 20),
            Text(
              '加载失败',
              style: PicpacTypography.contentTitle.copyWith(
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: PicpacTypography.caption.copyWith(color: Colors.white),
            ),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: const Text('重试')),
          ],
        ),
      ),
    );
  }
}

class ItemCategoryPill extends StatelessWidget {
  const ItemCategoryPill({
    super.key,
    required this.label,
    this.compact = false,
  });

  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (label.trim().isEmpty) return const SizedBox.shrink();
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 11,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFC7F1E8),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFF7FD8CE), width: 1),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: PicpacTypography.caption.copyWith(
          color: const Color(0xFF115753),
        ),
      ),
    );
  }
}

class ItemSheetHeader extends StatelessWidget {
  const ItemSheetHeader({
    super.key,
    required this.title,
    required this.onClose,
  });

  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: double.infinity,
        minHeight: 52,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 0,
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD8D8DD),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(36, 25, 36, 3),
            child: Text(title, style: PicpacTypography.contentTitle),
          ),
          Positioned(
            right: -9,
            top: 18,
            child: IconButton(
              onPressed: onClose,
              icon: const Icon(Icons.close_rounded),
              iconSize: 24,
              color: const Color(0xFF33363D),
            ),
          ),
        ],
      ),
    );
  }
}

class ItemSheetActionButton extends StatelessWidget {
  const ItemSheetActionButton({
    super.key,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 49,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          disabledBackgroundColor: color.withValues(alpha: 0.55),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
          elevation: 4,
          shadowColor: const Color(0x22000000),
        ),
        child: Text(label, style: PicpacTypography.action),
      ),
    );
  }
}
