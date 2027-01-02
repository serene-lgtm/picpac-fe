import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/app/theme.dart';
import 'package:picpac_fe/features/checklists/data/checklist_repository.dart';
import 'package:picpac_fe/features/items/data/item.dart';
import 'package:picpac_fe/features/items/data/item_repository.dart';
import 'package:picpac_fe/features/items/presentation/widgets/item_shared_widgets.dart';
import 'package:picpac_fe/features/me/data/me_repository.dart';
import 'package:picpac_fe/features/packs/data/pack.dart';
import 'package:picpac_fe/features/packs/data/pack_repository.dart';
import 'package:picpac_fe/features/packs/presentation/pages/create_pack_page.dart';
import 'package:picpac_fe/shared/widgets/action_sheet_layout.dart';
import 'package:picpac_fe/shared/widgets/app_toast.dart';
import 'package:picpac_fe/shared/widgets/creation_sheet.dart';
import 'package:picpac_fe/shared/widgets/draft_pencil.dart';
import 'package:picpac_fe/shared/widgets/keyboard_dismiss_region.dart';
import 'package:picpac_fe/shared/widgets/module_floating_add_button.dart';

class _Items extends Fake implements ItemRepository {
  @override
  Future<List<ItemCategory>> listCategories() async => const [
    ItemCategory(id: 'tech', key: 'tech', name: '数码'),
  ];

  @override
  Future<List<Item>> listItems({
    String? userId,
    String? q,
    String? categoryId,
  }) async => [
    const Item(id: 'phone', name: '手机', categoryId: 'tech'),
    const Item(id: 'bank', name: '充电宝', categoryId: 'tech'),
    const Item(id: 'passport', name: '护照'),
    for (var i = 1; i <= 12; i++) Item(id: '$i', name: '备用$i'),
  ].where((item) => item.name.contains(q ?? '')).toList();
}

class _Packs extends Fake implements PackRepository {
  final created = <Pack>[];
  final added = <String>[];
  final deleted = <String>[];
  bool failCreate = false;

  @override
  Future<Pack> updatePackProfile({
    required String packId,
    required String name,
    String description = '',
  }) async =>
      created[0] = Pack(id: packId, name: name, items: created.single.items);

  @override
  Future<Pack> addPackItems({
    required String packId,
    required List<String> itemIds,
  }) async {
    added.addAll(itemIds);
    return created[0] = Pack(
      id: packId,
      name: created.single.name,
      items: [...created.single.items, ...itemIds],
    );
  }

  @override
  Future<void> deletePack(String packId) async {
    deleted.add(packId);
    created.removeWhere((pack) => pack.id == packId);
  }

  @override
  Future<List<Pack>> listPacks({String? userId, String? q}) async => created;

  @override
  Future<Pack> createPack({
    required String name,
    String? description,
    List<String> itemIds = const [],
  }) async {
    if (failCreate) throw StateError('create failed');
    final pack = Pack(id: 'new', name: name, items: itemIds);
    created.add(pack);
    return pack;
  }

  @override
  Future<Pack> getPack(String packId) async => created.single;
}

class _Checklists extends Fake implements ChecklistRepository {}

class _Me extends Fake implements MeRepository {}

void main() {
  final add = find.descendant(
    of: find.byType(ModuleFloatingAddButton),
    matching: find.byType(FilledButton),
  );
  final input = find.descendant(
    of: find.byType(CreationSheet),
    matching: find.byType(TextField),
  );
  final more = find.byIcon(Icons.more_horiz);
  final submit = find.widgetWithText(FilledButton, '创建套组');
  final append = find.widgetWithText(FilledButton, '添加');
  final back = find.byIcon(Icons.chevron_left_rounded);
  final close = find.byIcon(Icons.close_rounded);

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<_Packs> start(WidgetTester tester, {String name = '日本旅行套组'}) async {
    final packs = _Packs();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => KeyboardDismissRegion(child: child!),
        theme: PicpacTheme.light(),
        home: PacksPage(
          packRepository: packs,
          itemRepository: _Items(),
          checklistRepository: _Checklists(),
          meRepository: _Me(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, add);
    expect(find.text('接下来选择物品'), findsOneWidget);
    await tester.enterText(input, name);
    await tap(tester, find.text('下一步'));
    return packs;
  }

  testWidgets(
    'rename stays local until creation and keeps the picker position',
    (tester) async {
      final packs = await start(tester);
      await tap(tester, find.text('充电宝'));
      await tap(tester, find.text('手机'));
      await tester.drag(find.byType(ListView).first, const Offset(0, -250));
      await tester.pumpAndSettle();
      final position = tester.getTopLeft(find.text('备用2'));
      expect(more, findsNothing);
      await tap(tester, back);
      expect(tester.widget<TextField>(input).controller!.text, '日本旅行套组');
      expect(find.widgetWithText(CreationSheet, '已选 2 件物品'), findsOneWidget);
      await tester.enterText(input, '  ');
      await tap(tester, find.text('下一步'));
      expect(find.text('请输入套组名称'), findsOneWidget);
      await tester.enterText(input, ' 东京旅行套组 ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(input, findsOneWidget);
      await tap(tester, find.text('下一步'));
      expect(tester.getTopLeft(find.text('备用2')), position);
      expect(find.text('东京旅行套组'), findsOneWidget);
      expect(packs.created, isEmpty);
      await tap(tester, submit);
      expect(packs.created.single.name, '东京旅行套组');
      expect(packs.created.single.items, ['bank', 'phone']);
      expect(find.byType(PackDetailPage), findsOneWidget);
      await tester.pump(AppToast.duration);
    },
  );

  testWidgets(
    'picker footer stays above the safe area and adds an empty pack',
    (tester) async {
      final packs = await start(tester);
      final footer = find.byType(ActionFooter);
      expect(tester.getSize(footer).height, 64);
      tester.view.padding = const FakeViewPadding(bottom: 34);
      await tester.pumpAndSettle();
      expect(tester.getSize(footer).height, 90);
      expect(find.text('完成'), findsNothing);
      final count = tester.getRect(find.text('已选 0 项'));
      final button = tester.getRect(submit);
      expect(button.height, greaterThanOrEqualTo(48));
      expect(count.right, lessThan(button.left));
      expect(count.center.dy, closeTo(button.center.dy, 1));
      expect(button.bottom, lessThanOrEqualTo(568 - 34));
      await tap(tester, submit);
      expect(packs.created.single.items, isEmpty);
      await tester.pump(AppToast.duration);
    },
  );

  testWidgets('footer previews the latest three selections across searches', (
    tester,
  ) async {
    await start(tester);
    final thumbnails = find.descendant(
      of: find.byType(ActionFooter),
      matching: find.byType(ItemImageFrame),
    );
    Iterable<String> previewIds() => tester
        .widgetList<ItemImageFrame>(thumbnails)
        .map((frame) => frame.item.id);

    expect(thumbnails, findsNothing);
    for (final name in ['手机', '充电宝', '护照']) {
      await tap(tester, find.text(name));
    }
    expect(previewIds(), ['phone', 'bank', 'passport']);
    final first = tester.getRect(thumbnails.first);
    final second = tester.getRect(thumbnails.at(1));
    expect(first.overlaps(second), isTrue);
    expect(
      tester.getRect(thumbnails.last).right,
      lessThan(tester.getRect(find.text('已选 3 项')).left),
    );
    await tester.enterText(find.byType(TextField), '备用');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tap(tester, find.text('备用1'));
    expect(previewIds(), ['bank', 'passport', '1']);
    expect(find.text('已选 4 项'), findsOneWidget);
    await tap(tester, find.text('备用1'));
    expect(previewIds(), ['phone', 'bank', 'passport']);
    expect(find.text('已选 3 项'), findsOneWidget);
  });

  testWidgets('large text keeps the footer usable after a failed creation', (
    tester,
  ) async {
    final packs = await start(tester, name: '长' * 20);
    await tap(tester, find.text('手机'));
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(more, findsNothing);
    expect(submit.hitTestable(), findsOneWidget);
    packs.failCreate = true;
    await tap(tester, submit);
    expect(find.text('创建失败，请稍后重试'), findsOneWidget);
    expect(find.text('已选 1 项'), findsOneWidget);
    expect(packs.created, isEmpty);
    packs.failCreate = false;
    await tester.pump(AppToast.duration);
    await tap(tester, submit);
    expect(packs.created.single.items, ['phone']);
    await tester.pump(AppToast.duration);
  });

  testWidgets('creation transitions directly to detail and back to the list', (
    tester,
  ) async {
    final packs = await start(tester);
    await tap(tester, find.text('手机'));
    await tester.tap(submit);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.byType(PackItemPickerPage), findsOneWidget);
    expect(find.byType(PackDetailPage), findsOneWidget);
    expect(find.text('我的套组'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('套组已创建'), findsOneWidget);
    expect(more, findsOneWidget);
    expect(find.byType(CreationSheet, skipOffstage: false), findsNothing);
    expect(find.byType(PackItemPickerPage, skipOffstage: false), findsNothing);
    await tester.pump(AppToast.duration);
    await tap(tester, back);
    expect(find.text('我的套组'), findsOneWidget);
    expect(find.text(packs.created.single.name), findsOneWidget);
  });

  testWidgets('only details manage a saved pack, picker adds new items', (
    tester,
  ) async {
    final packs = await start(tester);
    await tap(tester, find.text('手机'));
    await tap(tester, submit);
    await tester.pump(AppToast.duration);
    await tap(tester, more);
    await tap(tester, find.text('编辑套组名'));
    await tester.enterText(find.byType(TextField).last, '周末');
    await tap(tester, find.text('保存'));
    await tester.pump(AppToast.duration);
    await tap(tester, find.text('添加'));
    expect(more, findsNothing);
    expect(tester.widget<FilledButton>(append).onPressed, isNull);
    await tap(tester, find.text('充电宝'));
    expect(find.text('已选 2 项'), findsOneWidget);
    await tap(tester, back);
    expect(find.text('周末'), findsOneWidget);
    expect(packs.added, isEmpty);
    await tap(tester, find.text('添加'));
    await tap(tester, find.text('充电宝'));
    await tap(tester, append);
    expect(packs.added, ['bank']);
    expect(find.text('添加成功'), findsOneWidget);
    await tester.pump(AppToast.duration);
    await tap(tester, more);
    await tap(tester, find.text('删除套组'));
    await tap(tester, find.text('删除'));
    expect(packs.deleted, ['new']);
    expect(find.text('我的套组'), findsOneWidget);
    expect(find.byType(PackDetailPage), findsNothing);
    await tester.pump(AppToast.duration);
  });

  testWidgets('back restores name, selection, filter and query across steps', (
    tester,
  ) async {
    final packs = await start(tester);
    await tap(tester, find.text('手机'));
    await tap(tester, find.text('数码'));
    await tester.enterText(find.byType(TextField), '充电');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tap(tester, find.text('充电宝'));
    await tap(tester, back);
    expect(find.text('已选 2 件物品'), findsOneWidget);
    expect(tester.widget<TextField>(input).controller!.text, '日本旅行套组');
    await tester.enterText(input, '周末出行');
    await tap(tester, find.text('下一步'));
    expect(find.text('周末出行'), findsOneWidget);
    expect(find.text('已选 2 项'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '充电',
    );
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    expect(find.text('护照'), findsNothing);
    await tap(tester, find.text('手机'));
    expect(find.text('已选 1 项'), findsOneWidget);
    expect(packs.created, isEmpty);
    await tap(tester, submit);
    expect(packs.created.single.name, '周末出行');
    expect(packs.created.single.items, ['bank']);
    await tester.pump(AppToast.duration);
  });

  testWidgets(
    'iOS edge swipe reveals the same sheet with the live selection count',
    (tester) async {
      await start(tester);
      await tap(tester, find.text('手机'));
      final sheet = find.byType(CreationSheet, skipOffstage: false);
      final original = tester.element(sheet);
      final swipe = await tester.startGesture(const Offset(1, 240));
      await swipe.moveBy(const Offset(30, 0));
      await tester.pump();
      await swipe.moveBy(const Offset(180, 0));
      await tester.pump();
      expect(tester.element(find.byType(CreationSheet)), same(original));
      expect(find.text('已选 1 件物品'), findsOneWidget);
      expect(find.byType(PackItemPickerPage), findsOneWidget);
      await swipe.up();
      await tester.pumpAndSettle();
      expect(find.byType(PackItemPickerPage), findsNothing);
      await tap(tester, find.text('下一步'));
      expect(find.text('已选 1 项'), findsOneWidget);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'iOS closes the discard dialog before disposing the name editor',
    (tester) async {
      final packs = await start(tester);
      await tap(tester, find.text('手机'));
      await tap(tester, back);
      await tester.enterText(input, '新名称');
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(30, 30));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tap(tester, find.text('继续创建'));
      await tap(tester, find.text('下一步'));
      await tap(tester, back);
      await tap(tester, close);
      await tester.tap(find.text('放弃创建'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final sheet = find.byType(CreationSheet);
      expect(
        ModalRoute.of(tester.element(sheet))!.animation!.isCompleted,
        isTrue,
      );
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(find.text('我的套组'), findsOneWidget);
      expect(packs.created, isEmpty);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'system back, scrim and close protect selections until discard',
    (tester) async {
      final packs = await start(tester, name: '长' * 20);
      expect(find.byType(DraftPencil), findsNothing);
      expect(more, findsNothing);
      await tap(tester, find.text('手机'));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(input, findsOneWidget);
      await tester.enterText(input, '新名称');
      await tap(tester, close);
      await tap(tester, find.text('继续创建'));
      await tap(tester, find.text('下一步'));
      expect(find.text('已选 1 项'), findsOneWidget);
      await tap(tester, back);
      await tester.tapAt(const Offset(30, 90));
      await tester.pumpAndSettle();
      await tap(tester, find.text('放弃创建'));
      expect(packs.created, isEmpty);
      expect(packs.deleted, isEmpty);
      await tap(tester, add);
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      await tap(tester, close);
      expect(find.byType(CreationSheet), findsNothing);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );
}
