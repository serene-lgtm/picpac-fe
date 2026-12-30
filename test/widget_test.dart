import 'package:flutter/material.dart';
import 'package:picpac_fe/features/me/data/account_security.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/app/theme.dart';
import 'package:picpac_fe/core/network/api_client.dart';
import 'package:picpac_fe/features/checklists/data/checklist.dart';
import 'package:picpac_fe/features/checklists/data/checklist_repository.dart';
import 'package:picpac_fe/features/checklists/presentation/pages/checklist_import_page.dart';
import 'package:picpac_fe/features/items/data/item.dart';
import 'package:picpac_fe/features/items/data/preset_item.dart';
import 'package:picpac_fe/features/items/data/item_repository.dart';
import 'package:picpac_fe/features/items/presentation/pages/items_page.dart';
import 'package:picpac_fe/features/me/data/me.dart';
import 'package:picpac_fe/features/me/data/me_repository.dart';
import 'package:picpac_fe/features/me/presentation/widgets/me_dashboard_widgets.dart';
import 'package:picpac_fe/features/packs/data/pack.dart';
import 'package:picpac_fe/features/packs/data/pack_repository.dart';
import 'package:picpac_fe/features/packs/presentation/pages/create_pack_page.dart';
import 'package:picpac_fe/shared/widgets/app_toast.dart';
import 'package:picpac_fe/shared/widgets/module_floating_add_button.dart';

void main() {
  testWidgets('personal dashboard uses the short stat labels', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MeStatsCard(itemCount: 1, packCount: 2, checklistCount: 3),
        ),
      ),
    );
    expect(find.text('物品资产'), findsOneWidget);
    expect(find.text('套组'), findsOneWidget);
    expect(find.text('清单'), findsOneWidget);
  });

  testWidgets('item creation confirms success even if list refresh fails', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 932);
    addTearDown(tester.view.reset);
    final items = _FakeItemRepository(initialItems: const []);
    await tester.pumpWidget(_buildItemsPage(itemRepository: items));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(ModuleFloatingAddButton),
        matching: find.byType(FilledButton),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('逐一添加'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '旅行充电器');
    await tester.tap(find.text('选择分类 *'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('电子产品').last);
    await tester.pumpAndSettle();

    items.failList = true;
    await tester.ensureVisible(find.text('保存'));
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, '编辑'), findsOneWidget);
    expect(find.text('旅行充电器'), findsOneWidget);
    expect(find.text('添加成功'), findsOneWidget);
    await tester.pump(AppToast.duration);
    expect(find.byType(AppToast), findsNothing);
  });

  testWidgets(
    'checklist import confirms the write before refreshing the detail',
    (tester) async {
      final items = _FakeItemRepository(
        initialItems: const [Item(id: 'item-1', name: '护照')],
      );
      final checklists = _FakeChecklistRepository();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push<Checklist>(
                  MaterialPageRoute<Checklist>(
                    builder: (_) => ChecklistImportPage.add(
                      checklistId: 'checklist-1',
                      checklistRepository: checklists,
                      itemRepository: items,
                      packRepository: _FakePackRepository(),
                    ),
                  ),
                ),
                child: const Text('打开导入'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开导入'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('护照'));
      await tester.pump();
      await tester.tap(find.text('添加'));
      await tester.pumpAndSettle();
      expect(find.text('打开导入'), findsOneWidget);
      expect(find.text('添加成功'), findsOneWidget);
      await tester.pump(AppToast.duration);
      expect(find.byType(AppToast), findsNothing);
    },
  );

  testWidgets(
    'pack name stays above the iPhone keyboard and opens the picker',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(375, 667);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _buildItemsPage(itemRepository: _FakeItemRepository(initialItems: [])),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('套组'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(ModuleFloatingAddButton),
          matching: find.byType(FilledButton),
        ),
      );
      await tester.pumpAndSettle();

      final name = find.byType(TextField);
      final next = find.widgetWithText(FilledButton, '下一步');
      await tester.showKeyboard(name);
      tester.view.viewInsets = const FakeViewPadding(bottom: 350);
      await tester.enterText(name, ' 周末出行 ');
      await tester.pumpAndSettle();
      expect(tester.getBottomRight(name).dy, lessThan(317));
      expect(tester.getBottomRight(next).dy, lessThan(317));
      expect(next.hitTestable(), findsOneWidget);

      await tester.testTextInput.receiveAction(TextInputAction.done);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.text('接下来选择物品'), findsOneWidget);
      expect(tester.widget<TextField>(name).controller!.text, ' 周末出行 ');
      expect(tester.testTextInput.isVisible, isFalse);

      await tester.showKeyboard(name);
      tester.view.viewInsets = const FakeViewPadding(bottom: 350);
      await tester.pumpAndSettle();
      await tester.tap(next);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      final picker = find.byType(PackItemPickerPage);
      expect(picker, findsOneWidget);
      expect(tester.widget<PackItemPickerPage>(picker).packName, '周末出行');
      expect(find.text('接下来选择物品'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('shows items returned by repository', (tester) async {
    await tester.pumpWidget(
      _buildItemsPage(
        itemRepository: _FakeItemRepository(
          initialItems: const [
            Item(
              id: '1',
              name: '手机',
              categoryId: 'category-1',
              categoryKey: 'electronics',
              categoryName: '电子产品',
            ),
          ],
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('物品'), findsAtLeastNWidgets(1));
    expect(find.text('手机'), findsOneWidget);
  });

  testWidgets('shows blank state when item list is empty', (tester) async {
    await tester.pumpWidget(
      _buildItemsPage(
        itemRepository: _FakeItemRepository(initialItems: const []),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('请添加一些物品吧！'), findsOneWidget);
  });

  testWidgets('category tab filters items locally by name fallback', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildItemsPage(
        itemRepository: _FakeItemRepository(
          initialItems: const [
            Item(id: '1', name: '护照', categoryName: '其他'),
            Item(
              id: '2',
              name: '手机',
              categoryId: 'category-1',
              categoryKey: 'electronics',
              categoryName: '电子产品',
            ),
          ],
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('护照'), findsOneWidget);
    expect(find.text('手机'), findsOneWidget);

    final otherTab = find.byKey(const ValueKey('item-category-tab-category-2'));

    await tester.tap(otherTab);
    await tester.pumpAndSettle();

    expect(find.text('护照'), findsOneWidget);
    expect(find.text('手机'), findsNothing);

    await tester.tap(otherTab);
    await tester.pumpAndSettle();

    expect(find.text('护照'), findsOneWidget);
    expect(find.text('手机'), findsOneWidget);
  });
}

Widget _buildItemsPage({required ItemRepository itemRepository}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: PicpacTheme.light(),
    home: ItemsPage(
      repository: itemRepository,
      packRepository: _FakePackRepository(),
      checklistRepository: _FakeChecklistRepository(),
      meRepository: _FakeMeRepository(),
    ),
  );
}

class _FakeItemRepository implements ItemRepository {
  _FakeItemRepository({required List<Item> initialItems})
    : _items = initialItems;

  List<Item> _items;
  bool failList = false;

  @override
  Future<List<PresetGroup>> listPresetItems() async => const [];

  @override
  Future<int> importPresetItems(List<String> keys) async => 0;
  static const _categories = [
    ItemCategory(id: 'category-1', key: 'electronics', name: '电子产品'),
    ItemCategory(id: 'category-2', key: 'other', name: '其他'),
  ];

  @override
  Future<List<ItemCategory>> listCategories() async => _categories;

  @override
  Future<Item> createItem({
    required String name,
    String? description,
    String? categoryId,
    String? userId,
    MultipartFilePart? image,
    List<MultipartFilePart> photos = const [],
  }) async {
    final category = _categories.firstWhere(
      (category) => category.id == categoryId,
      orElse: () => _categories.first,
    );
    final item = Item(
      id: '${_items.length + 1}',
      name: name,
      description: description ?? '',
      userId: userId ?? '',
      categoryId: category.id,
      categoryKey: category.key,
      categoryName: category.name,
    );
    _items = [item, ..._items];
    return item;
  }

  @override
  Future<List<ItemDraft>> generateItemDrafts(String text) async {
    return const [
      ItemDraft(
        name: '护照夹',
        categoryId: 'category-2',
        categoryKey: 'other',
        categoryName: '其他',
      ),
    ];
  }

  @override
  Future<List<Item>> batchCreateItems(List<ItemDraft> drafts) async {
    final created = <Item>[];
    for (final draft in drafts) {
      final category = _categories.firstWhere(
        (category) => category.id == draft.categoryId,
        orElse: () => _categories.first,
      );
      created.add(
        Item(
          id: '${_items.length + created.length + 1}',
          name: draft.name,
          description: draft.description,
          categoryId: category.id,
          categoryKey: category.key,
          categoryName: category.name,
        ),
      );
    }
    _items = [...created, ..._items];
    return created;
  }

  @override
  Future<List<Item>> listItems({
    String? userId,
    String? q,
    String? categoryId,
  }) async {
    if (failList) throw StateError('List refresh failed');
    final categoryItems = categoryId == null || categoryId.isEmpty
        ? _items
        : _items
              .where((item) => item.categoryId == categoryId)
              .toList(growable: false);
    final keyword = q?.trim().toLowerCase();
    if (keyword == null || keyword.isEmpty) return categoryItems;
    return categoryItems
        .where(
          (item) =>
              item.name.toLowerCase().contains(keyword) ||
              item.description.toLowerCase().contains(keyword),
        )
        .toList(growable: false);
  }

  @override
  Future<Item> getItem(String itemId) async {
    return _items.firstWhere((item) => item.id == itemId);
  }

  @override
  Future<Item> updateItem({
    required String itemId,
    required String name,
    String? description,
    String? categoryId,
    MultipartFilePart? image,
    List<MultipartFilePart> photos = const [],
  }) async {
    final index = _items.indexWhere((item) => item.id == itemId);
    final category = _categories.firstWhere(
      (category) => category.id == categoryId,
      orElse: () => _categories.first,
    );
    final item = Item(
      id: itemId,
      name: name,
      description: description ?? '',
      categoryId: category.id,
      categoryKey: category.key,
      categoryName: category.name,
    );
    if (index == -1) {
      _items = [item, ..._items];
    } else {
      _items = [..._items.take(index), item, ..._items.skip(index + 1)];
    }
    return item;
  }

  @override
  Future<void> deleteItem(String itemId) async {
    _items = _items.where((item) => item.id != itemId).toList(growable: false);
  }
}

class _FakePackRepository implements PackRepository {
  @override
  Future<List<Pack>> listPacks({String? userId, String? q}) async => const [];

  @override
  Future<Pack> getPack(String packId) async {
    return Pack(id: packId, name: '测试套组');
  }

  @override
  Future<Pack> createPack({
    required String name,
    String? description,
    List<String> itemIds = const [],
  }) async {
    return Pack(
      id: 'pack-1',
      name: name,
      description: description ?? '',
      items: itemIds,
      status: 'created',
    );
  }

  @override
  Future<Pack> updatePackProfile({
    required String packId,
    required String name,
    String description = '',
  }) async {
    return Pack(
      id: packId,
      name: name,
      description: description,
      items: const [],
      status: 'created',
    );
  }

  @override
  Future<Pack> addPackItems({
    required String packId,
    required List<String> itemIds,
  }) async {
    return Pack(id: packId, name: '测试套组', items: itemIds, status: 'created');
  }

  @override
  Future<Pack> removePackItems({
    required String packId,
    required List<String> itemIds,
  }) async {
    return Pack(id: packId, name: '测试套组', status: 'created');
  }

  @override
  Future<void> deletePack(String packId) async {}
}

class _FakeChecklistRepository implements ChecklistRepository {
  @override
  Future<List<Checklist>> listChecklists({String? userId, String? q}) async {
    return const [];
  }

  @override
  Future<Checklist> getChecklist(String checklistId) async {
    return Checklist(id: checklistId, name: '测试清单', targetDate: '2026-07-01');
  }

  @override
  Future<Checklist> createChecklist({
    required String name,
    required String targetDate,
    String description = '',
    String? userId,
    List<ChecklistItemInput> items = const [],
  }) async {
    return Checklist(
      id: 'checklist-1',
      name: name,
      targetDate: targetDate,
      description: description,
      status: 'created',
      items: [
        for (var index = 0; index < items.length; index++)
          ChecklistLineItem(
            id: 'line-$index',
            referenceType: items[index].referenceType,
            referenceId: items[index].itemId,
            snapshotName: items[index].snapshotName,
          ),
      ],
    );
  }

  @override
  Future<Checklist> updateChecklist({
    required String checklistId,
    required String name,
    required String targetDate,
    String description = '',
  }) async {
    return Checklist(
      id: checklistId,
      name: name,
      targetDate: targetDate,
      description: description,
    );
  }

  @override
  Future<Checklist> addLineItems({
    required String checklistId,
    required List<ChecklistItemInput> items,
  }) async {
    return createChecklist(
      name: '测试清单',
      targetDate: '2026-07-01',
      items: items,
    );
  }

  @override
  Future<Checklist> removeLineItems({
    required String checklistId,
    required List<String> lineItemIds,
  }) async {
    return Checklist(id: checklistId, name: '测试清单', targetDate: '2026-07-01');
  }

  @override
  Future<Checklist> updateLineItemStatus({
    required String checklistId,
    required String lineItemId,
    required String status,
  }) async {
    return Checklist(
      id: checklistId,
      name: '测试清单',
      targetDate: '2026-07-01',
      items: [
        ChecklistLineItem(
          id: lineItemId,
          referenceType: 'item',
          referenceId: 'item-1',
          status: status,
        ),
      ],
    );
  }

  @override
  Future<void> deleteChecklist(String checklistId) async {}
}

class _FakeMeRepository implements MeRepository {
  @override
  Future<void> resetPassword({
    required String phone,
    required String code,
    required String newPassword,
  }) async {}

  @override
  Future<AccountSecurity> getSecurity() async =>
      const AccountSecurity(phone: '138****8000', passwordSetup: false);
  @override
  Future<void> setupPassword({
    required String phone,
    required String password,
  }) async {}

  @override
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {}
  @override
  Future<MeUser> getMe() async {
    return const MeUser(
      id: 'user-1',
      profile: MeProfile(username: '测试用户'),
    );
  }

  @override
  Future<MeUser> updateProfile({
    required String username,
    required String gender,
    String birthday = '',
    MultipartFilePart? avatar,
  }) async {
    return MeUser(
      id: 'user-1',
      profile: MeProfile(
        username: username,
        gender: gender,
        birthday: birthday,
      ),
    );
  }
}
