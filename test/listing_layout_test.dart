import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/app/theme.dart';
import 'package:picpac_fe/features/checklists/data/checklist.dart';
import 'package:picpac_fe/features/checklists/data/checklist_repository.dart';
import 'package:picpac_fe/features/checklists/presentation/pages/checklists_page.dart';
import 'package:picpac_fe/features/checklists/presentation/widgets/checklist_list_widgets.dart';
import 'package:picpac_fe/features/checklists/presentation/widgets/checklist_sunset.dart';
import 'package:picpac_fe/features/items/data/item.dart';
import 'package:picpac_fe/features/items/data/item_repository.dart';
import 'package:picpac_fe/features/items/presentation/pages/items_page.dart';
import 'package:picpac_fe/features/items/presentation/widgets/item_icon_image.dart';
import 'package:picpac_fe/features/me/data/me_repository.dart';
import 'package:picpac_fe/features/packs/data/pack.dart';
import 'package:picpac_fe/features/packs/data/pack_repository.dart';
import 'package:picpac_fe/features/packs/presentation/widgets/pack_avatar.dart';
import 'package:picpac_fe/shared/widgets/bottom_nav.dart';
import 'package:picpac_fe/shared/widgets/module_floating_add_button.dart';

class _Library extends Fake
    implements
        ItemRepository,
        PackRepository,
        ChecklistRepository,
        MeRepository {
  @override
  Future<List<Checklist>> listChecklists({String? userId, String? q}) async => [
    for (var i = 1; i <= 8; i++)
      Checklist(id: 'c$i', name: '清单$i', targetDate: '2027-01-01'),
  ];

  @override
  Future<List<ItemCategory>> listCategories() async => const [
    ItemCategory(id: '1', key: 'electronics', name: '电子设备'),
    ItemCategory(id: '2', key: 'daily_use', name: '日用品'),
  ];

  @override
  Future<List<Item>> listItems({
    String? userId,
    String? q,
    String? categoryId,
  }) async => [
    const Item(
      id: 'camera',
      name: '相机',
      iconUrl: 'https://example.org/item_icons/electronics/camera.webp?x=1',
      categoryId: '1',
      categoryName: '电子设备',
    ),
    for (var i = 1; i <= 12; i++)
      Item(id: 'item$i', name: '一件名称很长的旅行日用品$i', categoryId: '2'),
  ];

  @override
  Future<List<Pack>> listPacks({String? userId, String? q}) async => [
    const Pack(id: 'a', name: '数码随行', items: ['camera', 'item1', 'item2']),
    for (var i = 1; i <= 6; i++) Pack(id: 'p$i', name: '一个非常长的套组名称$i'),
  ];
}

void main() {
  testWidgets('sunset and wider row gaps stay on the checklist home', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 870);
    tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    addTearDown(tester.view.reset);
    final data = _Library();
    await tester.pumpWidget(
      MaterialApp(
        theme: PicpacTheme.light(),
        home: ChecklistsPage(
          checklistRepository: data,
          itemRepository: data,
          packRepository: data,
          meRepository: data,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final cards = find.byType(ChecklistCard);
    double gap() =>
        tester.getTopLeft(cards.at(1)).dy -
        tester.getBottomLeft(cards.first).dy;
    expect(tester.getSize(find.byType(ChecklistSunset)), const Size(400, 220));
    expect(tester.getTopLeft(cards.first), const Offset(20, 182));
    expect(gap(), 12);
    expect(
      tester.getBottomLeft(cards.at(5)).dy,
      lessThan(tester.getTopLeft(find.byType(ModuleFloatingAddButton)).dy),
    );

    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(ChecklistSunset), findsNothing);
    await tester.enterText(find.byType(TextField), '清单');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(gap(), 9);
    expect(
      tester.getTopLeft(cards.first).dy -
          tester.getTopLeft(find.byType(ListView)).dy,
      20,
    );
  });

  for (final compact in [false, true]) {
    testWidgets(
      'listing layout, filters and bottom clearance, compact=$compact',
      (tester) async {
        final size = compact ? const Size(320, 568) : const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
        addTearDown(tester.view.reset);
        final data = _Library();
        await tester.pumpWidget(
          MaterialApp(
            theme: PicpacTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(compact ? 1.6 : 1)),
              child: child!,
            ),
            home: ItemsPage(
              repository: data,
              packRepository: data,
              checklistRepository: data,
              meRepository: data,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final add = find.byType(ModuleFloatingAddButton);
        final button = find.descendant(
          of: add,
          matching: find.byType(FilledButton),
        );
        final nav = find.byType(BottomNav);
        final tab = find.byKey(const ValueKey('item-category-tab-1'));
        final all = find.byKey(const ValueKey('item-category-all'));
        void checkControls(BottomTab expected) {
          expect(tester.widget<BottomNav>(nav).currentTab, expected);
          expect(add, findsOneWidget);
          final style = tester.widget<FilledButton>(button).style!;
          expect(style.backgroundColor!.resolve({}), const Color(0xFFFC819E));
          expect(style.foregroundColor!.resolve({}), Colors.white);
          expect(
            tester.getBottomRight(button),
            Offset(size.width - 18, size.height - 34 - 92),
          );
          expect(tester.getSize(button), const Size.square(58));
        }

        void checkListing() {
          final verticalList = find.byWidgetPredicate(
            (widget) =>
                widget is ListView && widget.scrollDirection == Axis.vertical,
          );
          expect(
            tester.getBottomLeft(verticalList).dy,
            lessThan(tester.getTopLeft(nav).dy),
          );
          final image = tester.widget<Image>(
            find.descendant(
              of: find.byType(ItemIconImage).first,
              matching: find.byType(Image),
            ),
          );
          expect(
            (image.image as ResizeImage).imageProvider,
            const AssetImage('assets/preset_item_tiles/camera.webp'),
          );
        }

        Future<void> scrollToEnd(Finder target, Finder last) async {
          await tester.fling(target, const Offset(0, -500), 3000);
          await tester.pumpAndSettle();
          expect(
            tester.getBottomLeft(last).dy,
            lessThan(tester.getTopLeft(button).dy),
          );
          expect(tester.takeException(), isNull);
        }

        checkControls(BottomTab.item);
        checkListing();
        final mysteryTile = find.image(
          const AssetImage('assets/common/cover_tile.webp'),
        );
        expect(tester.getSize(mysteryTile.first), const Size.square(51));
        final cameraCard = find.byKey(const ValueKey('camera'));
        final cameraCategory = find.descendant(
          of: cameraCard,
          matching: find.text('电子设备'),
        );
        final cardSize = tester.getSize(cameraCard);
        expect(cameraCategory, findsOneWidget);
        await tester.tap(tab);
        await tester.pumpAndSettle();
        expect(find.text('相机'), findsOneWidget);
        expect(cameraCategory, findsOneWidget);
        expect(tester.getSize(cameraCard), cardSize);
        expect(
          tester.getSize(find.byType(ItemIconImage)),
          const Size.square(51),
        );
        expect(find.textContaining('旅行日用品'), findsNothing);
        await tester.tap(all);
        await tester.pumpAndSettle();
        expect(cameraCategory, findsOneWidget);
        await scrollToEnd(find.text('相机'), find.text('一件名称很长的旅行日用品12'));

        await tester.tap(find.text('套组'));
        await tester.pumpAndSettle();
        checkControls(BottomTab.pack);
        checkListing();
        final covers = find.byType(PackAvatar);
        final width = (size.width - 40 - 14) / 2;
        expect(tester.getSize(covers.first), Size.square(width));
        expect(
          tester.getTopLeft(covers.at(1)) - tester.getTopLeft(covers.first),
          Offset(width + 14, 0),
        );
        for (final (index, text) in [
          (0, '数码随行'),
          (0, '3 件物品'),
          (1, '一个非常长的套组名称1'),
        ]) {
          final caption = find.text(text);
          final widget = tester.widget<Text>(caption);
          expect(widget.textAlign, TextAlign.center);
          expect(widget.maxLines, 1);
          expect(widget.overflow, TextOverflow.ellipsis);
          expect(
            tester.getCenter(caption).dx,
            tester.getCenter(covers.at(index)).dx,
          );
        }
        expect(mysteryTile, findsOneWidget);
        final emptyBox = find.descendant(
          of: covers.at(1),
          matching: find.image(
            const AssetImage('assets/preset_avatars/pack/open_box.webp'),
          ),
        );
        expect(tester.getSize(emptyBox), Size.square(width * .70));
        expect(find.byType(ItemIconImage), findsNWidgets(2));
        await scrollToEnd(covers.first, find.text('一个非常长的套组名称6'));
        expect(tester.getSize(covers.last), Size.square(width));

        await tester.tap(find.text('清单'));
        await tester.pumpAndSettle();
        checkControls(BottomTab.checklist);
        final cards = find.byType(ChecklistCard);
        await scrollToEnd(cards.first, cards.last);
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.text('清单名称 *'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
