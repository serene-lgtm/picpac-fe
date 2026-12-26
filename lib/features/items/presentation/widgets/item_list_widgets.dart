import 'package:flutter/material.dart';

import '../../../../shared/widgets/listing_style.dart';
import '../../../../shared/widgets/module_empty_state.dart';
import '../../../../shared/widgets/module_top_bar.dart';
import '../../data/item.dart';
import 'item_shared_widgets.dart';

class ItemsHeader extends StatelessWidget {
  const ItemsHeader({super.key, required this.onSearch});

  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    return ModuleTopBar(
      title: '我的物品',
      foregroundColor: ListingStyle.header,
      trailing: Icons.search_rounded,
      onTrailingTap: onSearch,
    );
  }
}

class ItemCategoryTabs extends StatelessWidget {
  const ItemCategoryTabs({
    super.key,
    required this.categories,
    required this.selectedCategoryId,
    required this.onSelected,
    this.showAll = false,
    this.padding = const EdgeInsets.fromLTRB(18, 12, 18, 0),
  });

  final List<ItemCategory> categories;
  final String? selectedCategoryId;
  final ValueChanged<String?> onSelected;
  final bool showAll;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const SizedBox(height: 8);
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: categories.length + (showAll ? 1 : 0),
        separatorBuilder: (context, index) => SizedBox(width: showAll ? 6 : 8),
        itemBuilder: (context, index) {
          final category = showAll && index == 0
              ? null
              : categories[showAll ? index - 1 : index];
          final selected = category?.id == selectedCategoryId;
          return _ItemCategoryTab(
            key: category == null
                ? const ValueKey('item-category-all')
                : ValueKey('item-category-tab-${category.id}'),
            label: category?.name ?? '全部',
            selected: selected,
            listing: showAll,
            onTap: () => onSelected(selected ? null : category?.id),
          );
        },
      ),
    );
  }
}

class _ItemCategoryTab extends StatelessWidget {
  const _ItemCategoryTab({
    super.key,
    required this.label,
    required this.selected,
    required this.listing,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool listing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final background = listing
        ? (selected ? ListingStyle.surface : Colors.transparent)
        : (selected ? Colors.white : Colors.white.withValues(alpha: .18));
    final style = listing
        ? TextStyle(
            color: const Color(0xFF113D39),
            fontSize: 14.5,
            height: 1.2,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          )
        : Theme.of(context).textTheme.labelLarge?.copyWith(
            color: selected ? const Color(0xFF3DB7B5) : Colors.black54,
            fontSize: 13,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          );
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: listing ? 8 : 0),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            alignment: Alignment.center,
            constraints: listing ? const BoxConstraints(minWidth: 66) : null,
            padding: EdgeInsets.symmetric(horizontal: listing ? 12 : 17),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(999),
              border: listing
                  ? null
                  : Border.all(
                      color: Colors.white.withValues(alpha: selected ? 1 : .22),
                    ),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
        ),
      ),
    );
  }
}

class ItemsBlank extends StatelessWidget {
  const ItemsBlank({
    super.key,
    required this.onRefresh,
    this.categoryBarHeight = 52,
    this.onOpenPresets,
  });

  final Future<void> Function() onRefresh;
  final double categoryBarHeight;
  final VoidCallback? onOpenPresets;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ModuleEmptyState(
        message: '请添加一些物品吧！',
        semanticLabel: '空物品列表',
        topInset: categoryBarHeight,
        action: onOpenPresets == null
            ? null
            : FilledButton.icon(
                onPressed: onOpenPresets,
                icon: const Icon(Icons.playlist_add_rounded, size: 24),
                label: const Text(
                  '快速添加常用物品',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF167672),
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                ),
              ),
      ),
    );
  }
}

class ItemsList extends StatelessWidget {
  const ItemsList({
    super.key,
    required this.items,
    required this.onRefresh,
    required this.onItemSelected,
  });

  final List<Item> items;
  final Future<void> Function() onRefresh;
  final ValueChanged<Item> onItemSelected;

  @override
  Widget build(BuildContext context) {
    return ListingListView(
      onRefresh: onRefresh,
      top: 6,
      spacing: 9,
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return _ItemCard(
          key: ValueKey(item.id),
          item: item,
          onTap: () => onItemSelected(item),
        );
      },
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({super.key, required this.item, required this.onTap});

  final Item item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return Material(
      color: ListingStyle.surface.withValues(alpha: 0.85),
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          child: Row(
            children: [
              ItemImageFrame(
                item: item,
                size: 51,
                iconSize: 36,
                borderRadius: 12,
                tiled: true,
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ListingStyle.title,
                    ),
                    if (item.categoryName.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        item.categoryName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ListingStyle.caption,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ItemListTile extends StatelessWidget {
  const ItemListTile({super.key, required this.item, required this.onTap});

  final Item item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppItemTile(
      item: item,
      title: item.name,
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
    );
  }
}

class AlphabetIndex extends StatelessWidget {
  const AlphabetIndex({super.key});

  static const _letters = [
    'A',
    'B',
    'C',
    'D',
    'E',
    'F',
    'G',
    'H',
    'I',
    'J',
    'K',
    'L',
    'M',
    'N',
    'O',
    'P',
    'Q',
    'R',
    'S',
    'T',
    'U',
    'V',
    'W',
    'X',
    'Y',
    'Z',
    '#',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final letter in _letters)
          Text(
            letter,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Colors.black.withValues(alpha: 0.72),
              fontSize: 9,
              fontWeight: FontWeight.w500,
            ),
          ),
      ],
    );
  }
}
