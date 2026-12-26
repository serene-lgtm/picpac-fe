import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'listing_style.dart';

enum BottomTab { checklist, pack, item, me }

class BottomNav extends StatelessWidget {
  const BottomNav({super.key, required this.currentTab, this.onTabSelected});

  final BottomTab currentTab;
  final ValueChanged<BottomTab>? onTabSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Material(
        color: ListingStyle.surface,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (final tab in BottomTab.values)
                Expanded(
                  child: _NavItem(
                    tab: tab,
                    active: tab == currentTab,
                    onTap: onTabSelected == null
                        ? null
                        : () => onTabSelected!(tab),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.tab,
    required this.active,
    required this.onTap,
  });

  final BottomTab tab;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isItem = tab == BottomTab.item;
    final highlight = isItem
        ? const Color(0xFFD9F5DE)
        : const Color(0xFFD9F3E9);

    return Semantics(
      button: true,
      selected: active,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Center(
          child: Ink(
            width: 68,
            height: 54,
            decoration: ShapeDecoration(
              color: active ? highlight : Colors.transparent,
              shape: const StadiumBorder(),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SvgPicture.asset(
                  tab.assetPath,
                  width: 28,
                  height: 28,
                  excludeFromSemantics: true,
                  colorMapper: active ? null : const _InactiveIconColors(),
                ),
                const SizedBox(height: 2),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      tab.label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: active
                            ? const Color(0xFF115753)
                            : _InactiveIconColors.ink,
                        fontSize: 12,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        height: 1.3,
                      ),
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
}

// Keep the face and other inset details visible in the grayscale icons.
class _InactiveIconColors extends ColorMapper {
  const _InactiveIconColors();

  static const ink = Color(0xFF414141);

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) {
    return switch (color.toARGB32()) {
      0xFFFEC7B4 => const Color(0xFFC4C4C4),
      0xFFA7E399 => const Color(0xFFE4E4E4),
      0xFFFC819E => const Color(0xFF777777),
      _ => ink,
    };
  }
}

extension on BottomTab {
  String get label {
    return switch (this) {
      BottomTab.checklist => '清单',
      BottomTab.pack => '套组',
      BottomTab.item => '物品',
      BottomTab.me => '我的',
    };
  }

  String get assetPath => 'assets/navigation/$name.svg';
}
