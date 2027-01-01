import 'package:flutter/material.dart';

import '../../../../app/typography.dart';
import '../../../../shared/widgets/listing_card.dart';
import '../../../items/data/item.dart';
import '../../../items/presentation/widgets/item_listing_tile.dart';
import '../../../packs/data/pack.dart';
import 'checklist_theme.dart';

enum ChecklistImportMode { item, pack }

class ChecklistImportTabs extends StatelessWidget {
  const ChecklistImportTabs({
    super.key,
    required this.mode,
    required this.onChanged,
  });

  final ChecklistImportMode mode;
  final ValueChanged<ChecklistImportMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: const Color(0xEEF7F7FA),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          _tab('从物品导入', ChecklistImportMode.item),
          _tab('从套组导入', ChecklistImportMode.pack),
        ],
      ),
    );
  }

  Widget _tab(String label, ChecklistImportMode value) {
    final selected = mode == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(value),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x1A000000),
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Text(label, style: PicpacTypography.tab(selected)),
        ),
      ),
    );
  }
}

class ChecklistPackImportTile extends StatelessWidget {
  const ChecklistPackImportTile({
    super.key,
    required this.pack,
    required this.itemsById,
    required this.selectedItemIds,
    required this.lockedItemIds,
    required this.expanded,
    required this.onTogglePack,
    required this.onToggleExpanded,
    required this.onToggleItem,
  });

  final Pack pack;
  final Map<String, Item> itemsById;
  final Set<String> selectedItemIds;
  final Set<String> lockedItemIds;
  final bool expanded;
  final VoidCallback onTogglePack;
  final VoidCallback onToggleExpanded;
  final ValueChanged<String> onToggleItem;

  bool get _allSelected {
    if (pack.items.isEmpty) return false;
    return pack.items.every(selectedItemIds.contains);
  }

  bool get _allLocked {
    if (pack.items.isEmpty) return false;
    return pack.items.every(lockedItemIds.contains);
  }

  @override
  Widget build(BuildContext context) {
    final names = pack.items
        .map((id) => itemsById[id]?.name)
        .whereType<String>()
        .take(3)
        .join('、');
    return Column(
      children: [
        Material(
          color: checklistCardColor,
          borderRadius: BorderRadius.circular(8),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 104),
            child: Row(
              children: [
                const SizedBox(width: 16),
                _SelectionCircle(
                  selected: _allSelected,
                  locked: _allLocked,
                  onTap: onTogglePack,
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: InkWell(
                    onTap: onToggleExpanded,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pack.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PicpacTypography.listTitle,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${pack.items.length}件',
                          style: PicpacTypography.caption,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          names.isEmpty ? pack.description : names,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PicpacTypography.caption,
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onToggleExpanded,
                  icon: Icon(
                    expanded
                        ? Icons.keyboard_arrow_down_rounded
                        : Icons.chevron_right_rounded,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (expanded)
          for (final itemId in pack.items) ...[
            const SizedBox(height: ListingCard.spacing),
            SelectableItemTile(
              item: itemsById[itemId],
              title: itemsById[itemId]?.name ?? itemId,
              selected: selectedItemIds.contains(itemId),
              locked: lockedItemIds.contains(itemId),
              onTap: () => onToggleItem(itemId),
            ),
          ],
      ],
    );
  }
}

class _SelectionCircle extends StatelessWidget {
  const _SelectionCircle({
    required this.selected,
    required this.onTap,
    this.locked = false,
  });

  final bool selected;
  final VoidCallback onTap;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: locked ? null : onTap,
      child: CircleAvatar(
        radius: 11,
        backgroundColor: selected
            ? locked
                  ? const Color(0xFFB8C6C5)
                  : checklistPrimary
            : Colors.transparent,
        child: selected
            ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
            : Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFC7CDD2)),
                ),
              ),
      ),
    );
  }
}
