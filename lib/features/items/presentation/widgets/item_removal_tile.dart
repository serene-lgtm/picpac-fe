import 'package:flutter/material.dart';

import '../../../../app/typography.dart';
import '../../data/item.dart';
import 'item_listing_tile.dart';

const _selectionColor = Color(0xFFF7418F);

class ItemRemovalTile extends StatelessWidget {
  const ItemRemovalTile({
    super.key,
    required this.name,
    required this.item,
    required this.checked,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final Item? item;
  final bool checked;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: selected,
      enabled: onTap != null,
      label: '移除$name',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        clipBehavior: Clip.antiAlias,
        color: selected ? const Color(0xFFFFEFF4) : const Color(0xE0EAFFFB),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: selected ? _selectionColor : Colors.white),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              children: [
                _buildIndicator(context),
                const SizedBox(width: 6),
                ItemListingAvatar(item: item),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: PicpacTypography.listTitle.copyWith(
                      color: checked
                          ? const Color(0xFF65716F)
                          : PicpacTypography.ink,
                      decoration: checked ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIndicator(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.all(5),
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? _selectionColor : null,
          border: selected
              ? null
              : Border.all(color: primary.withValues(alpha: .55), width: 1.5),
        ),
        child: selected
            ? const Icon(Icons.remove_rounded, size: 18, color: Colors.white)
            : null,
      ),
    );
  }
}
