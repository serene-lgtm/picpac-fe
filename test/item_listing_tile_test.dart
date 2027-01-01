import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/app/theme.dart';
import 'package:picpac_fe/features/checklists/data/checklist.dart';
import 'package:picpac_fe/features/checklists/data/checklist_repository.dart';
import 'package:picpac_fe/features/checklists/presentation/pages/checklist_detail_page.dart';
import 'package:picpac_fe/features/checklists/presentation/pages/checklist_import_page.dart';
import 'package:picpac_fe/features/items/data/item.dart';
import 'package:picpac_fe/features/items/data/item_repository.dart';
import 'package:picpac_fe/features/items/presentation/widgets/item_icon_image.dart';
import 'package:picpac_fe/features/items/presentation/widgets/item_list_widgets.dart';
import 'package:picpac_fe/features/items/presentation/widgets/item_listing_tile.dart';
import 'package:picpac_fe/features/items/presentation/widgets/item_shared_widgets.dart';
import 'package:picpac_fe/features/packs/data/pack.dart';
import 'package:picpac_fe/features/packs/data/pack_repository.dart';
import 'package:picpac_fe/features/packs/presentation/pages/create_pack_page.dart';
import 'package:picpac_fe/shared/widgets/listing_card.dart';

const _items = [
  Item(id: '1', name: '充电宝', categoryName: '电子设备'),
  Item(
    id: '2',
    name: '唇膏',
    categoryName: '护肤美妆',
    iconUrl: '/item_icons/beauty/lip_balm.webp',
  ),
];
const _pack = Pack(id: 'p', name: '随身物品', items: ['1', '2']);
const _checklist = Checklist(
  id: 'c',
  name: '周末出行',
  targetDate: '2026-12-31',
  items: [
    ChecklistLineItem(id: 'a', referenceType: 'item', referenceId: '1'),
    ChecklistLineItem(
      id: 'b',
      referenceType: 'item',
      referenceId: '2',
      status: 'checked',
    ),
    ChecklistLineItem(id: 's', referenceType: 'snapshot', snapshotName: '备用袋'),
  ],
);

class _Data extends Fake
    implements ItemRepository, PackRepository, ChecklistRepository {
  @override
  Future<List<Item>> listItems({
    String? userId,
    String? q,
    String? categoryId,
  }) async => _items;

  @override
  Future<List<ItemCategory>> listCategories() async => const [];

  @override
  Future<List<Pack>> listPacks({String? userId, String? q}) async => [_pack];

  @override
  Future<Pack> getPack(String packId) async => _pack;

  @override
  Future<Checklist> getChecklist(String checklistId) async => _checklist;
}

void main() {
  testWidgets(
    'library, pack and checklist rows use the same tiled images and geometry',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final data = _Data();
      final cards = find.byType(ListingCard);
      final circles = find.byType(ItemSelectionCircle);

      Future<void> show(Widget page) async {
        await tester.pumpWidget(
          MaterialApp(theme: PicpacTheme.light(), home: page),
        );
        await tester.pumpAndSettle();
      }

      void checkRows({bool selectable = true}) {
        final cover = find
            .image(const AssetImage('assets/common/cover_tile.webp'))
            .first;
        final icon = find.byType(ItemIconImage).first;
        expect(tester.getSize(cover), const Size.square(51));
        expect(tester.getSize(icon), const Size.square(51));
        expect(tester.getTopLeft(cover).dx, 30);
        expect(tester.getTopLeft(icon).dx, 30);
        expect(tester.getSize(cards.first), const Size(350, 69));
        expect(
          tester.getTopLeft(cards.at(1)).dy -
              tester.getBottomLeft(cards.first).dy,
          9,
        );
        expect(tester.getTopLeft(find.text('充电宝')).dx, 96);
        if (selectable) {
          expect(
            tester.getCenter(circles.first).dx,
            tester.getTopRight(cards.first).dx - 34,
          );
          expect(
            tester.getCenter(circles.first).dy,
            tester.getCenter(cover).dy,
          );
        }
      }

      await show(
        Scaffold(
          body: ItemsList(
            items: _items,
            onRefresh: () async {},
            onItemSelected: (_) {},
          ),
        ),
      );
      checkRows(selectable: false);
      await show(
        PackItemPickerPage(
          packName: _pack.name,
          itemRepository: data,
          packRepository: data,
        ),
      );
      checkRows();
      await tester.tap(circles.first);
      await tester.pumpAndSettle();
      expect(find.text('已选 1 项'), findsOneWidget);
      checkRows();

      await show(
        PackDetailPage(
          pack: _pack,
          items: _items,
          itemRepository: data,
          packRepository: data,
        ),
      );
      checkRows(selectable: false);
      await show(
        ChecklistImportPage.add(
          checklistId: 'c',
          checklistRepository: data,
          itemRepository: data,
          packRepository: data,
          initialSelectedIds: const {'2'},
        ),
      );
      checkRows();
      await tester.tap(circles.last);
      await tester.pumpAndSettle();
      expect(find.text('已选中 1 个物品'), findsOneWidget);
      await tester.tap(find.text('从套组导入'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_pack.name));
      await tester.pumpAndSettle();
      checkRows();
      await tester.tap(circles.first);
      await tester.pumpAndSettle();
      expect(find.text('已选中 2 个物品'), findsOneWidget);

      await show(
        ChecklistDetailPage(
          checklist: _checklist,
          checklistRepository: data,
          itemRepository: data,
          packRepository: data,
        ),
      );
      checkRows();
      expect(
        tester.widget<Text>(find.text('唇膏')).style!.decoration,
        TextDecoration.lineThrough,
      );
      expect(
        find.image(const AssetImage('assets/common/cover_tile.webp')),
        findsNWidgets(2),
      );
      await tester.tap(find.byIcon(Icons.search_rounded));
      await tester.pumpAndSettle();
      checkRows();
    },
  );

  testWidgets(
    'large text grows the row without stretching the photo or fallback cover',
    (tester) async {
      const photo = 'https://example.org/photo.jpg';
      const item = Item(
        id: 'photo',
        name: '旅行随身收纳袋和洗漱用品',
        categoryName: '个人护理及日用品',
        photos: [ItemPhoto(id: 'p', displayImageUrl: photo)],
      );
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SelectableItemTile(
              item: item,
              title: item.name,
              selected: true,
              locked: false,
              onTap: () {},
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.image(const NetworkImage(photo))),
        const Size.square(51),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getSize(
          find.image(const AssetImage('assets/common/cover_tile.webp')),
        ),
        const Size.square(51),
      );
      expect(tester.getSize(find.byType(ListingCard)).height, greaterThan(69));
      expect(tester.takeException(), isNull);
    },
  );
}
