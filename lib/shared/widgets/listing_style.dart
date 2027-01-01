import 'package:flutter/material.dart';

import '../../app/typography.dart';
import 'module_floating_add_button.dart';

/// Shared by the item library, packs and checklists.
abstract final class ListingStyle {
  static const surface = Color(0xFFFFFEF9);
  static const header = PicpacTypography.heading;
  static const inset = 20.0;
  static EdgeInsets listPadding({double top = 0, required double bottom}) =>
      EdgeInsets.fromLTRB(inset, top, inset, bottom);

  static final title = PicpacTypography.listTitle;
  static final caption = PicpacTypography.caption;
}

/// Stop the scrolling surface above the translucent navigation bar.
class ListingListView extends StatelessWidget {
  const ListingListView({
    super.key,
    required this.onRefresh,
    required this.top,
    required this.spacing,
    required this.itemCount,
    required this.itemBuilder,
  });

  final RefreshCallback onRefresh;
  final double top;
  final double spacing;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom:
            MediaQuery.paddingOf(context).bottom + moduleFloatingButtonBottom,
      ),
      child: RefreshIndicator(
        onRefresh: onRefresh,
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (bounds) =>
              const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.white, Colors.transparent],
              ).createShader(
                Rect.fromLTWH(0, bounds.height - 42, bounds.width, 42),
              ),
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: ListingStyle.listPadding(
              top: top,
              bottom: moduleFloatingButtonClearance,
            ),
            itemCount: itemCount,
            separatorBuilder: (_, _) => SizedBox(height: spacing),
            itemBuilder: itemBuilder,
          ),
        ),
      ),
    );
  }
}
