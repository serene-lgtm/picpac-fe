import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/features/items/data/item.dart';
import 'package:picpac_fe/features/items/presentation/widgets/item_icon_image.dart';
import 'package:picpac_fe/features/items/presentation/widgets/item_list_widgets.dart';
import 'package:picpac_fe/features/items/presentation/widgets/item_shared_widgets.dart';

void main() {
  const icon =
      'https://example.com/item_icons/daily_use/tissues.webp?Signature=x%2By';

  Future<void> showTile(WidgetTester tester, Item item) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ItemListTile(item: item, onTap: () {}),
        ),
      ),
    );
  }

  Finder bundledIcon(String key) => find.byWidgetPredicate((widget) {
    if (widget is! Image) return false;
    final provider = widget.image;
    final asset = provider is ResizeImage ? provider.imageProvider : provider;
    return asset is AssetImage &&
        asset.assetName == 'assets/preset_item_tiles/$key.webp';
  });

  testWidgets('default and preset covers share the same background', (
    tester,
  ) async {
    await showTile(tester, const Item(id: '1', name: '眼罩'));
    final background = tester
        .widget<DefaultItemCover>(find.byType(DefaultItemCover))
        .backgroundColor;
    expect(background, const Color(0xFFD4E2DD));

    await showTile(tester, const Item(id: '2', name: '纸巾', iconUrl: icon));
    final frame = find.descendant(
      of: find.byType(ItemImageFrame),
      matching: find.byType(ColoredBox),
    );
    expect(tester.widget<ColoredBox>(frame).color, background);
  });

  for (final ext in ['webp', 'jpg']) {
    testWidgets('signed default .$ext renders the bundled mystery cover', (
      tester,
    ) async {
      final url = 'https://oss.example/items/default/cover.$ext?Signature=a';
      await showTile(tester, Item(id: 'x', name: '小样', coverImageUrl: url));
      expect(find.image(NetworkImage(url)), findsNothing);
      expect(
        find.image(const AssetImage('assets/common/cover.webp')),
        findsOneWidget,
      );
    });
  }

  testWidgets('a renamed preset uses the local icon without fetching OSS', (
    tester,
  ) async {
    final item = Item.fromJson({
      'id': '1',
      'name': '随身纸巾',
      'icon_url': icon,
      'cover_image_url': icon,
      'photos': [],
    });
    await showTile(tester, item);
    expect(find.image(const NetworkImage(icon)), findsNothing);
    await tester.pumpAndSettle();
    expect(bundledIcon('tissues'), findsOneWidget);
    expect(
      find.image(const AssetImage('assets/common/cover.webp')),
      findsNothing,
    );
  });

  testWidgets(
    'uploaded photo precedes a bundled icon even if cover is the icon',
    (tester) async {
      const photo = 'https://example.com/uploads/tissues.webp';
      await showTile(
        tester,
        const Item(
          id: '1',
          name: '纸巾',
          coverImageUrl: icon,
          iconUrl: icon,
          photos: [ItemPhoto(id: 'p', displayImageUrl: photo)],
        ),
      );
      expect(find.image(const NetworkImage(photo)), findsOneWidget);
      expect(bundledIcon('tissues'), findsNothing);
      // The widget test HTTP client fails the photo request.
      await tester.pumpAndSettle();
      expect(bundledIcon('tissues'), findsOneWidget);
    },
  );

  testWidgets(
    'unbundled icon tries OSS and falls back to the default cover on failure',
    (tester) async {
      const url = 'https://example.com/item_icons/daily_use/new_item.webp';
      await showTile(tester, const Item(id: '2', name: '纸巾', iconUrl: url));
      expect(find.image(const NetworkImage(url)), findsOneWidget);
      await tester.pumpAndSettle();
      expect(
        find.image(const AssetImage('assets/common/cover.webp')),
        findsOneWidget,
      );
    },
  );

  testWidgets('default cover without a URL opens item detail', (tester) async {
    var detailOpens = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ItemListTile(
            item: const Item(id: 'legacy', name: '头灯'),
            onTap: () => detailOpens++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ItemImageFrame));
    await tester.pumpAndSettle();
    expect(detailOpens, 1);
    expect(find.byType(InteractiveViewer), findsNothing);
    await tester.tap(find.text('头灯'));
    expect(detailOpens, 2);
  });

  testWidgets('cover and title both open item detail', (tester) async {
    var detailOpens = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ItemListTile(
            item: const Item(
              id: 'item-1',
              name: '衣服',
              coverImageUrl: 'https://example.com/display.jpg',
              photos: [
                ItemPhoto(
                  id: 'photo-1',
                  displayImageUrl: 'https://example.com/display.jpg',
                  sourceImageUrl: 'https://example.com/source.jpg',
                ),
              ],
            ),
            onTap: () => detailOpens++,
          ),
        ),
      ),
    );
    // Failed cover images must still route to item detail.
    await tester.pumpAndSettle();
    final cover = find.byType(ItemImageFrame);
    await tester.tapAt(tester.getTopLeft(cover) + const Offset(2, 25));
    await tester.pumpAndSettle();
    expect(detailOpens, 1);
    expect(find.byType(InteractiveViewer), findsNothing);
    await tester.tap(find.text('衣服'));
    await tester.pumpAndSettle();
    expect(detailOpens, 2);
    expect(find.byType(InteractiveViewer), findsNothing);
  });
}
