import 'package:flutter/material.dart';

import 'module_floating_add_button.dart';

/// Shared by the item library and pack grid, independent of picker styles.
abstract final class ListingStyle {
  static const surface = Color(0xFFFFFEF9);
  static const header = Color(0xFF0B2727);
  static const inset = 20.0;
  static const title = TextStyle(
    color: Color(0xFF173733),
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.25,
  );
  static const caption = TextStyle(
    color: Color(0xFF546D67),
    fontSize: 13,
    height: 1.25,
  );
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
            padding: EdgeInsets.fromLTRB(
              ListingStyle.inset,
              top,
              ListingStyle.inset,
              moduleFloatingButtonClearance,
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
