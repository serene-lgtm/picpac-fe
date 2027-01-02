import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/app/theme.dart';
import 'package:picpac_fe/core/network/api_client.dart';
import 'package:picpac_fe/features/checklists/data/checklist.dart';
import 'package:picpac_fe/features/checklists/data/checklist_repository.dart';
import 'package:picpac_fe/features/checklists/presentation/pages/checklists_page.dart';
import 'package:picpac_fe/features/items/data/item.dart';
import 'package:picpac_fe/features/items/data/item_repository.dart';
import 'package:picpac_fe/features/items/presentation/pages/items_page.dart';
import 'package:picpac_fe/features/items/presentation/widgets/item_shared_widgets.dart';
import 'package:picpac_fe/features/me/data/me.dart';
import 'package:picpac_fe/features/me/data/me_repository.dart';
import 'package:picpac_fe/features/packs/data/pack.dart';
import 'package:picpac_fe/features/packs/data/pack_repository.dart';
import 'package:picpac_fe/shared/widgets/app_toast.dart';
import 'package:picpac_fe/shared/widgets/bottom_nav.dart';
import 'package:picpac_fe/shared/widgets/module_floating_add_button.dart';

class _Data extends Fake
    implements
        ItemRepository,
        PackRepository,
        ChecklistRepository,
        MeRepository {
  Item passport = const Item(id: 'p', name: '护照', categoryId: 'docs');
  Item? created;
  Pack? pack;
  Checklist? checklist;
  Completer<MeUser>? pendingProfile;

  @override
  Future<MeUser> getMe() =>
      pendingProfile?.future ??
      Future.value(const MeUser(id: 'me', profile: MeProfile()));

  @override
  Future<List<ItemCategory>> listCategories() async => const [
    ItemCategory(id: 'docs', key: 'docs', name: '证件'),
    ItemCategory(id: 'other', key: 'other', name: '其他'),
  ];

  @override
  Future<List<Item>> listItems({
    String? q,
    String? userId,
    String? categoryId,
  }) async => [?created, passport];

  @override
  Future<Item> getItem(String itemId) async =>
      itemId == passport.id ? passport : created!;

  @override
  Future<Item> createItem({
    required String name,
    String? description,
    String? categoryId,
    String? userId,
    MultipartFilePart? image,
    List<MultipartFilePart> photos = const [],
  }) async => created = Item(id: 'new', name: name, categoryId: categoryId!);

  @override
  Future<List<ItemDraft>> generateItemDrafts(String text) async => [
    ItemDraft(name: text, categoryId: 'other', categoryName: '其他'),
  ];

  @override
  Future<List<Item>> batchCreateItems(List<ItemDraft> drafts) async => [
    await createItem(
      name: drafts.single.name,
      categoryId: drafts.single.categoryId,
    ),
  ];

  @override
  Future<Item> updateItem({
    required String itemId,
    required String name,
    String? description,
    String? categoryId,
    MultipartFilePart? image,
    List<MultipartFilePart> photos = const [],
  }) async => passport = Item(id: itemId, name: name, categoryId: categoryId!);

  @override
  Future<List<Pack>> listPacks({String? userId, String? q}) async => [?pack];

  @override
  Future<Pack> getPack(String packId) async => pack!;

  @override
  Future<Pack> createPack({
    required String name,
    String? description,
    List<String> itemIds = const [],
  }) async => pack = Pack(id: 'pack', name: name, items: itemIds);

  @override
  Future<List<Checklist>> listChecklists({String? userId, String? q}) async => [
    ?checklist,
  ];

  @override
  Future<Checklist> getChecklist(String checklistId) async => checklist!;

  @override
  Future<Checklist> createChecklist({
    required String name,
    required String targetDate,
    String description = '',
    String? userId,
    List<ChecklistItemInput> items = const [],
  }) async => checklist = Checklist(
    id: 'list',
    name: name,
    targetDate: targetDate,
    items: [
      ChecklistLineItem(
        id: 'line',
        referenceType: 'item',
        referenceId: items.single.itemId,
      ),
    ],
  );

  @override
  Future<Checklist> updateLineItemStatus({
    required String checklistId,
    required String lineItemId,
    required String status,
  }) async => checklist = Checklist(
    id: checklistId,
    name: checklist!.name,
    targetDate: checklist!.targetDate,
    items: [
      ChecklistLineItem(
        id: lineItemId,
        referenceType: 'item',
        referenceId: passport.id,
        status: status,
      ),
    ],
  );
}

void main() {
  late _Data data;
  setUp(() => data = _Data());

  Future<void> open(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: PicpacTheme.light(),
        home: ItemsPage(
          repository: data,
          packRepository: data,
          checklistRepository: data,
          meRepository: data,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  Future<void> create(
    WidgetTester tester,
    String tab,
    String action, {
    String? via,
  }) async {
    await open(tester);
    if (via != null) await tap(tester, find.text(via));
    await tap(tester, find.text(tab));
    await tap(tester, find.byType(ModuleFloatingAddButton));
    await tester.enterText(find.byType(TextField).first, '周末出行');
    await tap(tester, find.text('下一步'));
    await tap(tester, find.text('护照'));
    await tap(tester, find.text(action));
    expect(find.text(tab == '套组' ? '套组已创建' : '添加成功'), findsOneWidget);
    await tester.pump(AppToast.duration);
  }

  Future<void> rename(
    WidgetTester tester, {
    Future<void> Function(WidgetTester)? dismiss,
  }) async {
    await tap(tester, find.text('护照'));
    await tap(tester, find.text('编辑'));
    await tester.enterText(find.byType(TextFormField).first, '新护照');
    await tester.ensureVisible(find.text('保存'));
    await tap(tester, find.text('保存'));
    expect(find.text('修改成功'), findsOneWidget);
    await tester.pump(AppToast.duration);
    await (dismiss ?? back)(tester);
    await tester.pumpAndSettle();
    expect(find.text('新护照'), findsOneWidget);
    expect(find.text('护照'), findsNothing);
  }

  testWidgets('new checklist appears with changes made before first return', (
    tester,
  ) async {
    await create(tester, '清单', '创建清单');
    await tap(tester, find.byType(ItemSelectionCircle));
    await tap(tester, find.byIcon(Icons.chevron_left_rounded));
    expect(find.text('我的清单'), findsOneWidget);
    expect(find.text('周末出行'), findsOneWidget);
    expect(find.text('已打包 1/1 件'), findsOneWidget);
  });

  testWidgets('new pack returns to the refreshed pack list', (tester) async {
    await create(tester, '套组', '创建套组');
    await back(tester);
    expect(find.text('我的套组'), findsOneWidget);
    expect(find.text('周末出行'), findsOneWidget);
    expect(find.text('1 件物品'), findsOneWidget);
  });

  for (final tab in [BottomTab.pack, BottomTab.checklist]) {
    final isPack = tab == BottomTab.pack;
    final label = isPack ? '套组' : '清单';
    testWidgets(
      'back arrow returns to the $label tab after creation across tabs',
      (tester) async {
        await create(
          tester,
          label,
          isPack ? '创建套组' : '创建清单',
          via: isPack ? '清单' : '套组',
        );
        await tap(tester, find.byIcon(Icons.chevron_left_rounded));
        expect(find.text('我的$label'), findsOneWidget);
        expect(
          tester.widget<BottomNav>(find.byType(BottomNav)).currentTab,
          tab,
        );
        expect(find.text('周末出行'), findsOneWidget);
        expect(find.text('我的物品'), findsNothing);
      },
    );
  }

  testWidgets('Me keeps the shared navigation during loading and failure', (
    tester,
  ) async {
    final profile = data.pendingProfile = Completer<MeUser>();
    await open(tester);
    await tester.tap(find.text('我的'));
    await tester.pump();
    await tester.pump();
    final nav = find.byType(BottomNav);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tester.widget<BottomNav>(nav).currentTab, BottomTab.me);
    profile.completeError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(find.text('加载失败'), findsOneWidget);
    expect(tester.widget<BottomNav>(nav).currentTab, BottomTab.me);
    await tap(tester, find.text('物品'));
    expect(tester.widget<BottomNav>(nav).currentTab, BottomTab.item);
  });

  testWidgets('all routes into Me use the same icons and active tab', (
    tester,
  ) async {
    await open(tester);
    final nav = find.byType(BottomNav);
    for (final (label, tab) in [
      ('我的', BottomTab.me),
      ('套组', BottomTab.pack),
      ('我的', BottomTab.me),
      ('清单', BottomTab.checklist),
      ('我的', BottomTab.me),
      ('物品', BottomTab.item),
    ]) {
      await tap(tester, find.descendant(of: nav, matching: find.text(label)));
      expect(nav, findsOneWidget);
      expect(tester.widget<BottomNav>(nav).currentTab, tab);
      final icons = tester.widgetList<SvgPicture>(
        find.descendant(of: nav, matching: find.byType(SvgPicture)),
      );
      expect(icons, hasLength(BottomTab.values.length));
      for (final (index, icon) in icons.indexed) {
        final loader = icon.bytesLoader as SvgAssetLoader;
        final entry = BottomTab.values[index];
        expect(loader.assetName, 'assets/navigation/${entry.name}.svg');
        expect(loader.colorMapper == null, entry == tab);
      }
    }
  });

  for (final tab in ['套组', '清单', '我的']) {
    testWidgets('standalone checklist → $tab → items keeps a root route', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: PicpacTheme.light(),
          home: ChecklistsPage(
            itemRepository: data,
            packRepository: data,
            checklistRepository: data,
            meRepository: data,
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (tab != '清单') await tap(tester, find.text(tab));
      await tap(tester, find.text('物品'));
      expect(tester.takeException(), isNull);
      expect(find.text('我的物品'), findsOneWidget);
      expect(Navigator.canPop(tester.element(find.byType(ItemsPage))), isFalse);
    });
  }

  testWidgets('switching from Me to Items returns to the original item list', (
    tester,
  ) async {
    await open(tester);
    final original = tester.state(find.byType(ItemsPage));
    await tap(tester, find.text('我的'));
    await tap(tester, find.text('物品'));
    expect(tester.state(find.byType(ItemsPage)), same(original));
    expect(find.byType(ItemsPage, skipOffstage: false), findsOneWidget);
  });

  testWidgets('system back after editing an item refreshes the library', (
    tester,
  ) async {
    await open(tester);
    await rename(tester);
    expect(find.text('我的物品'), findsOneWidget);
  });

  for (final drag in [false, true]) {
    testWidgets(
      'editing a search result refreshes the library on ${drag ? 'drag' : 'barrier tap'}',
      (tester) async {
        await open(tester);
        await tap(tester, find.byIcon(Icons.search_rounded));
        await tester.enterText(find.byType(TextField), '护');
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pumpAndSettle();
        await rename(
          tester,
          dismiss: (tester) async {
            if (drag) {
              final top = tester.getTopLeft(find.byType(BottomSheet));
              await tester.dragFrom(
                top + const Offset(190, 8),
                const Offset(0, 400),
              );
            } else {
              await tester.tapAt(const Offset(100, 100));
            }
          },
        );
        expect(find.text('我的物品'), findsOneWidget);
      },
    );
  }

  testWidgets(
    'manual creation reveals a new item outside the current category',
    (tester) async {
      await open(tester);
      await tap(tester, find.text('证件'));
      await tap(tester, find.byType(ModuleFloatingAddButton));
      await tap(tester, find.text('逐一添加'));
      await tester.enterText(find.byType(TextFormField).first, '雨伞');
      await tap(tester, find.text('选择分类 *'));
      await tap(tester, find.text('其他').last);
      await tester.ensureVisible(find.text('保存'));
      await tap(tester, find.text('保存'));
      expect(find.widgetWithText(FilledButton, '编辑'), findsOneWidget);
      await tester.pump(AppToast.duration);
      await tap(tester, find.byIcon(Icons.close_rounded));
      expect(find.text('我的物品'), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('雨伞'), findsOneWidget);
      expect(find.text('护照'), findsOneWidget);
    },
  );

  for (final category in ['证件', '其他']) {
    testWidgets(
      'batch creation only clears a filter that hides new items ($category)',
      (tester) async {
        await open(tester);
        await tap(tester, find.text(category));
        await tap(tester, find.byType(ModuleFloatingAddButton));
        await tap(tester, find.text('AI 批量添加'));
        await tester.enterText(find.byType(TextField), '雨伞');
        await tester.pump();
        await tap(tester, find.text('开始解析'));
        await tap(tester, find.text('全部保存（1 件）'));
        await tester.pump(AppToast.duration);
        expect(find.text('雨伞'), findsOneWidget);
        expect(
          find.text('护照'),
          category == '其他' ? findsNothing : findsOneWidget,
        );
      },
    );
  }

  testWidgets('system back after editing a pack item refreshes the pack', (
    tester,
  ) async {
    await create(tester, '套组', '创建套组');
    await rename(tester);
    await back(tester);
    expect(find.bySemanticsLabel(RegExp('套组封面，新护照')), findsOneWidget);
  });

  testWidgets('checklist search keeps item edits and progress on system back', (
    tester,
  ) async {
    await create(tester, '清单', '创建清单');
    await tap(tester, find.byIcon(Icons.search_rounded));
    await rename(tester);
    await tap(tester, find.byType(ItemSelectionCircle));
    await back(tester);
    expect(find.text('已完成 1/1 项'), findsOneWidget);
    expect(find.text('新护照'), findsOneWidget);
  });
}
