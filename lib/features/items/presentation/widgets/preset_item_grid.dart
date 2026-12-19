import 'package:flutter/material.dart';

import '../../data/preset_item.dart';
import 'item_icon_image.dart';

class PresetItemGrid extends StatelessWidget {
  const PresetItemGrid({
    super.key,
    required this.items,
    required this.selected,
    required this.onToggle,
  });

  final List<PresetItem> items;
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  static const _columns = 4;
  static const _rowGap = 12.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = (constraints.maxWidth / 35).clamp(6.0, 10.0);
        final width = (constraints.maxWidth - (_columns - 1) * gap) / _columns;
        final height = (width + 26).clamp(92.0, 108.0);
        // Reserve two rows so switching to a smaller category keeps the tabs still.
        return ConstrainedBox(
          constraints: BoxConstraints(minHeight: height * 2 + _rowGap),
          child: Wrap(
            spacing: gap,
            runSpacing: _rowGap,
            children: [
              for (final item in items)
                SizedBox(
                  width: width,
                  height: height,
                  child: _PresetTile(
                    item: item,
                    selected: selected.contains(item.key),
                    onTap: () => onToggle(item.key),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _PresetTile extends StatelessWidget {
  const _PresetTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final PresetItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const teal = Color(0xFF28ABA3);
    final background = selected
        ? const Color(0xFFF0FBF9)
        : const Color(0xFFF6F8F8);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(15),
      side: BorderSide(
        width: 1.2,
        color: selected ? const Color(0xFF83D5CC) : const Color(0xFFE8EEEC),
      ),
    );
    return Semantics(
      checked: selected,
      child: Material(
        color: background,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
                child: Column(
                  children: [
                    Expanded(
                      child: LayoutBuilder(
                        builder: (_, bounds) => ItemIconImage(
                          presetKey: item.key,
                          url: item.iconUrl,
                          size: bounds.biggest.shortestSide,
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: selected
                            ? const Color(0xFF152625)
                            : const Color(0xFF697777),
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: background,
                  ),
                  child: Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    color: selected ? teal : const Color(0xFFC6D2D0),
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
