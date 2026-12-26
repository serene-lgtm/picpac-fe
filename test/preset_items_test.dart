import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/app/theme.dart';
import 'package:picpac_fe/features/checklists/data/checklist_repository.dart';
import 'package:picpac_fe/features/items/data/item.dart';
import 'package:picpac_fe/features/items/data/item_repository.dart';
import 'package:picpac_fe/features/items/data/preset_item.dart';
import 'package:picpac_fe/features/items/presentation/pages/items_page.dart';
import 'package:picpac_fe/features/me/data/me_repository.dart';
import 'package:picpac_fe/features/packs/data/pack_repository.dart';
import 'package:picpac_fe/shared/widgets/app_toast.dart';

class _Unused implements PackRepository, ChecklistRepository, MeRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Items implements ItemRepository {
  List<Item> items = [];
  bool failList = false;
  bool failLoad = false;
  bool failImport = false;
  int loads = 0;
  final imports = <List<String>>[];

  @override
  Future<List<ItemCategory>> listCategories() async => const [
    ItemCategory(id: '1', key: 'document', name: '证件'),
  ];

  @override
  Future<List<Item>> listItems({
    String? userId,
    String? q,
    String? categoryId,
  }) async {
    if (failList) throw StateError('list failed');
    return items;
  }

  @override
  Future<List<PresetGroup>> listPresetItems() async {
    loads++;
    if (failLoad) throw StateError('load failed');
    return const [
      PresetGroup(
        categoryKey: 'electronics',
        categoryName: '电子设备',
        items: [
          PresetItem(key: 'phone', name: '手机', iconUrl: ''),
          PresetItem(key: 'power_bank', name: '充电宝', iconUrl: ''),
          PresetItem(key: 'charging_cable', name: '数据线', iconUrl: ''),
          PresetItem(key: 'headphones', name: '耳机', iconUrl: ''),
          PresetItem(key: 'camera', name: '相机', iconUrl: ''),
          PresetItem(key: 'charger', name: '充电器', iconUrl: ''),
          PresetItem(key: 'ipad', name: 'iPad', iconUrl: ''),
          PresetItem(key: 'laptop', name: '电脑', iconUrl: ''),
        ],
      ),
      PresetGroup(
        categoryKey: 'document',
        categoryName: '证件',
        items: [PresetItem(key: 'id_card', name: '身份证', iconUrl: '')],
      ),
      PresetGroup(
        categoryKey: 'daily_use',
        categoryName: '日用品',
        items: [
          PresetItem(key: 'thermos', name: '保温杯', iconUrl: ''),
          PresetItem(key: 'tissues', name: '纸巾', iconUrl: ''),
          PresetItem(key: 'sanitary_pads', name: '卫生巾', iconUrl: ''),
        ],
      ),
      PresetGroup(
        categoryKey: 'medicine',
        categoryName: '药品',
        items: [
          PresetItem(key: 'cold_medicine', name: '感冒药', iconUrl: ''),
          PresetItem(key: 'painkillers', name: '止痛药', iconUrl: ''),
          PresetItem(key: 'anti_inflammatory', name: '消炎药', iconUrl: ''),
        ],
      ),
      PresetGroup(
        categoryKey: 'toiletries',
        categoryName: '洗漱用品',
        items: [
          PresetItem(key: 'toothbrush', name: '牙刷', iconUrl: ''),
          PresetItem(key: 'toothpaste', name: '牙膏', iconUrl: ''),
        ],
      ),
      PresetGroup(
        categoryKey: 'cosmetics',
        categoryName: '护肤美妆',
        items: [
          PresetItem(key: 'toner', name: '爽肤水', iconUrl: ''),
          PresetItem(key: 'face_cream', name: '面霜', iconUrl: ''),
          PresetItem(key: 'lip_balm', name: '唇膏', iconUrl: ''),
        ],
      ),
    ];
  }

  @override
  Future<int> importPresetItems(List<String> keys) async {
    imports.add(keys);
    if (failImport) throw StateError('import failed');
    items = [for (final key in keys) Item(id: key, name: '已添加$key')];
    return keys.length;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _show(
  WidgetTester tester,
  _Items items, {
  Size size = const Size(320, 568),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final unused = _Unused();
  await tester.pumpWidget(
    MaterialApp(
      theme: PicpacTheme.light(),
      home: ItemsPage(
        repository: items,
        packRepository: unused,
        checklistRepository: unused,
        meRepository: unused,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Future<void> _tab(WidgetTester tester, String name) async {
  await tester.tap(find.widgetWithText(Tab, name));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('skipping discards changes and reopening selects all presets', (
    tester,
  ) async {
    final items = _Items();
    await _show(tester, items);
    expect(items.loads, 0);
    await _tap(tester, '快速添加常用物品');
    expect(find.text('本类已选 8 / 8'), findsOneWidget);
    expect(find.text('一键添加（20 件）'), findsOneWidget);
    expect(find.text('身份证'), findsNothing);
    await _tap(tester, '清空');
    await _tap(tester, '跳过');
    expect(items.imports, isEmpty);
    await _tap(tester, '快速添加常用物品');
    expect(find.text('一键添加（20 件）'), findsOneWidget);
  });

  testWidgets(
    'shows four columns and keeps category and global selections independent',
    (tester) async {
      final items = _Items();
      await _show(tester, items);
      await _tap(tester, '快速添加常用物品');
      final first = tester.getCenter(find.text('手机'));
      expect(tester.getCenter(find.text('耳机')).dy, first.dy);
      expect(tester.getCenter(find.text('相机')).dx, first.dx);
      expect(tester.getCenter(find.text('相机')).dy, greaterThan(first.dy));
      final button = tester.getCenter(find.text('一键添加（20 件）'));
      await _tap(tester, '清空');
      expect(find.text('本类已选 0 / 8'), findsOneWidget);
      expect(find.text('一键添加（12 件）'), findsOneWidget);
      await _tab(tester, '证件');
      expect(find.text('手机'), findsNothing);
      expect(find.text('身份证'), findsOneWidget);
      expect(find.text('本类已选 1 / 1'), findsOneWidget);
      expect(tester.getCenter(find.text('一键添加（12 件）')), button);
      await _tap(tester, '身份证');
      await _tab(tester, '数码');
      expect(find.text('本类已选 0 / 8'), findsOneWidget);
      await _tap(tester, '全选');
      expect(find.text('一键添加（19 件）'), findsOneWidget);
      await _tap(tester, '充电器');
      await _tap(tester, '一键添加（18 件）');
      expect(items.imports, hasLength(1));
      expect(items.imports.single, hasLength(18));
      expect(items.imports.single, isNot(contains('charger')));
      expect(items.imports.single, isNot(contains('id_card')));
      expect(find.text('快速添加常用物品'), findsNothing);
      expect(find.text('已添加phone'), findsOneWidget);
      expect(find.text('已添加 18 件物品'), findsOneWidget);
      await tester.pump(AppToast.duration);
    },
  );

  testWidgets(
    'each category has bundled icons and no selection disables import',
    (tester) async {
      final items = _Items();
      await _show(tester, items, size: const Size(390, 702));
      await _tap(tester, '快速添加常用物品');
      final assets = <String>{};
      for (final label in ['数码', '证件', '日用', '药品', '洗漱', '护肤']) {
        await _tab(tester, label);
        for (final image in tester.widgetList<Image>(find.byType(Image))) {
          final provider = image.image;
          final asset = provider is ResizeImage
              ? provider.imageProvider
              : provider;
          if (asset is AssetImage &&
              asset.assetName.startsWith('assets/preset_item_tiles/')) {
            assets.add(asset.assetName);
          }
        }
        await _tap(tester, '清空');
      }
      expect(assets, hasLength(20));
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, '一键添加（0 件）'),
            )
            .onPressed,
        isNull,
      );
      await _tap(tester, '唇膏');
      await _tab(tester, '数码');
      await _tap(tester, '手机');
      await _tap(tester, '一键添加（2 件）');
      expect(items.imports, [
        ['phone', 'lip_balm'],
      ]);
      await tester.pump(AppToast.duration);
    },
  );

  testWidgets('failed list and empty category never offer presets', (
    tester,
  ) async {
    final items = _Items()..failList = true;
    await _show(tester, items);
    expect(find.text('快速添加常用物品'), findsNothing);
    items.failList = false;
    items.items = const [Item(id: '1', name: '手机', categoryId: '2')];
    await _tap(tester, '重试');
    await _tap(tester, '证件');
    expect(find.text('请添加一些物品吧！'), findsOneWidget);
    expect(find.text('快速添加常用物品'), findsNothing);
    expect(items.loads, 0);
  });

  testWidgets('load retry and failed import keep the selection usable', (
    tester,
  ) async {
    final items = _Items()..failLoad = true;
    await _show(tester, items);
    await _tap(tester, '快速添加常用物品');
    items.failLoad = false;
    await _tap(tester, '重新加载');
    await _tap(tester, '清空');
    await _tap(tester, '手机');
    items.failImport = true;
    await _tap(tester, '一键添加（13 件）');
    expect(find.text('添加失败，已保留选择，请重试'), findsOneWidget);
    items.failImport = false;
    await _tap(tester, '一键添加（13 件）');
    expect(items.imports, hasLength(2));
    expect(items.imports.first, hasLength(13));
    expect(items.imports.first.first, 'phone');
    expect(items.imports.last, items.imports.first);
    await tester.pump(AppToast.duration);
  });

  test('icons are fallback images, never uploaded photos', () {
    final icon = Item.fromJson({
      'id': '1',
      'name': '手机',
      'icon_url': '/phone.webp',
      'cover_image_url': '/phone.webp',
      'photos': [],
    }).normalizeImageUrls((s) => s.isEmpty ? '' : 'https://test$s');
    expect(icon.photos, isEmpty);
    expect(icon.imageUrls, ['https://test/phone.webp']);
    final photo = Item.fromJson({
      'id': '1',
      'name': '手机',
      'icon_url': '/phone.webp',
      'cover_image_url': '/p.jpg',
      'photos': [
        {'id': 'p', 'image_url': '/p.jpg'},
      ],
    });
    expect(photo.imageUrls, ['/p.jpg', '/phone.webp']);
    expect(photo.displayImageUrls, ['/p.jpg']);
  });
}
