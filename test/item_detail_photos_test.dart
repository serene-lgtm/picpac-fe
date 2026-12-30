import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/app/theme.dart';
import 'package:picpac_fe/app/typography.dart';
import 'package:picpac_fe/features/items/data/item.dart';
import 'package:picpac_fe/features/items/data/item_repository.dart';
import 'package:picpac_fe/features/items/presentation/widgets/item_detail_sheet.dart';
import 'package:picpac_fe/features/items/presentation/widgets/item_icon_image.dart';
import 'package:picpac_fe/shared/widgets/creation_sheet.dart';

class _Repository implements ItemRepository {
  _Repository(this.item);
  final Item item;
  @override
  Future<Item> getItem(String id) async => item;
  @override
  Future<List<ItemCategory>> listCategories() async => [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> open(
  WidgetTester tester,
  Item item, {
  double scale = 1,
  Size size = const Size(390, 844),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: PicpacTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showItemDetailSheet(
              context: context,
              item: item,
              itemRepository: _Repository(item),
            ),
            child: const Text('打开详情'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('打开详情'));
  await tester.pumpAndSettle();
}

void main() {
  for (final hasPhotos in [false, true]) {
    testWidgets('detail uses photos only: hasPhotos=$hasPhotos', (
      tester,
    ) async {
      final item = Item(
        id: 'item-1',
        name: '裙子',
        coverImageUrl: 'https://example.com/items/default/cover.webp',
        photos: hasPhotos
            ? const [
                ItemPhoto(
                  id: 'photo-1',
                  displayImageUrl: 'https://example.com/display.jpg',
                  sourceImageUrl: 'https://example.com/source.jpg',
                ),
              ]
            : const [],
      );
      await open(tester, item);
      expect(find.text('裙子'), findsOneWidget);
      if (!hasPhotos) {
        expect(find.byType(PageView), findsNothing);
        expect(
          tester.widget<DefaultItemCover>(find.byType(DefaultItemCover)).tiled,
          isTrue,
        );
      } else {
        expect(find.byType(PageView), findsOneWidget);
        expect(find.text('1 / 1'), findsNothing);
        expect(find.text('照片加载失败，点击查看原图'), findsOneWidget);
        expect(
          find.byType(Image).evaluate().any((element) {
            final provider = (element.widget as Image).image;
            return provider is NetworkImage &&
                provider.url == item.coverImageUrl;
          }),
          isFalse,
        );
        await tester.tap(find.text('照片加载失败，点击查看原图'));
        await tester.pumpAndSettle();
        final image = tester.widget<Image>(
          find.descendant(
            of: find.byType(InteractiveViewer),
            matching: find.byType(Image),
          ),
        );
        expect(
          (image.image as NetworkImage).url,
          item.photos.first.sourceImageUrl,
        );
      }
    });
  }

  const camera = Item(
    id: 'c',
    name: '拍立得',
    categoryId: 'elec',
    categoryName: '电子设备',
    description: '记得带相纸',
    iconUrl: 'https://example.com/item_icons/electronics/camera.webp',
  );

  testWidgets(
    'compact detail uses the preset, edit reuses creation and cancels cleanly',
    (tester) async {
      await open(tester, camera);
      expect(find.byType(PageView), findsNothing);
      expect(tester.getSize(find.byType(ItemIconImage)), const Size.square(60));
      expect(
        tester.widget<Text>(find.text('拍立得')).style,
        PicpacTypography.listTitle,
      );
      expect(
        tester.widget<Text>(find.text('记得带相纸')).style,
        PicpacTypography.body,
      );
      final edit = find.widgetWithText(FilledButton, '编辑');
      final editRect = tester.getRect(edit);
      expect(editRect.size, const Size(108, 48));
      await tester.tap(find.text('电子设备'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      await tester.tap(edit);
      await tester.pumpAndSettle();
      expect(find.byType(CreationSheet), findsOneWidget);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(tester.getRect(find.widgetWithText(FilledButton, '保存')), editRect);
      expect(find.text('照片 0/6'), findsOneWidget);
      expect(find.text('3/20'), findsOneWidget);
      expect(find.text('5/200'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, '新名称');
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.text('拍立得'), findsOneWidget);
      expect(find.text('新名称'), findsNothing);
      expect(edit, findsOneWidget);
      final height = tester.getSize(find.byType(BottomSheet)).height;
      final descriptionHeight = tester
          .getSize(find.text(camera.description))
          .height;
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      await open(
        tester,
        const Item(id: 'other', name: '转换插头', categoryName: '电子设备'),
      );
      expect(find.text('暂无描述'), findsNothing);
      expect(
        tester.getSize(find.byType(BottomSheet)).height,
        height - descriptionHeight - 16,
      );
    },
  );

  testWidgets('full-width carousel opens the currently selected original', (
    tester,
  ) async {
    await open(
      tester,
      const Item(
        id: 'p',
        name: '拍立得',
        photos: [
          ItemPhoto(id: 'a', displayImageUrl: 'https://example.com/a'),
          ItemPhoto(
            id: 'b',
            displayImageUrl: 'https://example.com/b',
            sourceImageUrl: 'https://example.com/original',
          ),
        ],
      ),
    );
    expect(tester.getSize(find.byType(PageView)).width, 390);
    expect(find.text('1 / 2'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-310, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    await tester.tap(find.byType(PageView));
    await tester.pumpAndSettle();
    final image = tester.widget<Image>(
      find.descendant(
        of: find.byType(InteractiveViewer),
        matching: find.byType(Image),
      ),
    );
    expect((image.image as NetworkImage).url, 'https://example.com/original');
    await tester.tap(find.byTooltip('关闭原图'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
  });

  testWidgets('long details scroll to edit on a small phone with large text', (
    tester,
  ) async {
    final item = Item(
      id: 'long',
      name: '随身' * 10,
      description: '相机' * 100,
      categoryName: '电子设备',
    );
    await open(tester, item, size: const Size(320, 568), scale: 1.6);
    expect(find.text(item.name), findsOneWidget);
    expect(find.text(item.description), findsOneWidget);
    await tester.ensureVisible(find.text('编辑'));
    await tester.pumpAndSettle();
    expect(find.text('编辑').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
