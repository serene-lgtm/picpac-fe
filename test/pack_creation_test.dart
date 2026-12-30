import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/app/theme.dart';
import 'package:picpac_fe/features/checklists/data/checklist_repository.dart';
import 'package:picpac_fe/features/items/data/item.dart';
import 'package:picpac_fe/features/items/data/item_repository.dart';
import 'package:picpac_fe/features/me/data/me_repository.dart';
import 'package:picpac_fe/features/packs/data/pack.dart';
import 'package:picpac_fe/features/packs/data/pack_repository.dart';
import 'package:picpac_fe/features/packs/presentation/pages/create_pack_page.dart';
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

  @override
  Future<List<Pack>> listPacks({String? userId, String? q}) async => created;

  @override
  Future<Pack> createPack({
    required String name,
    String? description,
    List<String> itemIds = const [],
  }) async {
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
    await tester.enterText(input, name);
    await tap(tester, find.text('下一步'));
    return packs;
  }

  testWidgets('rename stays local until done and keeps the picker position', (
    tester,
  ) async {
    final packs = await start(tester);
    await tap(tester, find.text('充电宝'));
    await tap(tester, find.text('手机'));
    await tester.drag(find.byType(ListView).first, const Offset(0, -250));
    await tester.pumpAndSettle();
    final position = tester.getTopLeft(find.text('备用2'));
    await tap(tester, find.byType(DraftPencil));
    expect(tester.widget<TextField>(input).controller!.text, '日本旅行套组');
    expect(find.widgetWithText(CreationSheet, '已选中2项'), findsOneWidget);
    await tester.enterText(input, '  ');
    await tap(tester, find.text('确定'));
    expect(find.text('请输入套组名称'), findsOneWidget);
    await tester.enterText(input, ' 东京旅行套组 ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(input, findsOneWidget);
    await tap(tester, find.text('确定'));
    expect(tester.getTopLeft(find.text('备用2')), position);
    await tap(tester, find.text('东京旅行套组'));
    await tester.enterText(input, '不保存');
    await tap(tester, close);
    expect(find.text('东京旅行套组'), findsOneWidget);
    expect(packs.created, isEmpty);
    await tap(tester, find.text('完成'));
    expect(packs.created.single.name, '东京旅行套组');
    expect(packs.created.single.items, ['bank', 'phone']);
    expect(find.byType(PackDetailPage), findsOneWidget);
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
    await tap(tester, find.text('日本旅行套组'));
    await tester.enterText(input, '周末');
    await tap(tester, find.text('确定'));
    await tap(tester, back);
    expect(tester.widget<TextField>(input).controller!.text, '周末');
    await tester.enterText(input, '周末出行');
    await tap(tester, find.text('下一步'));
    expect(find.text('周末出行'), findsOneWidget);
    expect(find.text('已选中2项'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '充电',
    );
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    expect(find.text('护照'), findsNothing);
    await tap(tester, find.text('手机'));
    expect(find.text('已选中1项'), findsOneWidget);
    expect(packs.created, isEmpty);
    await tap(tester, find.text('完成'));
    expect(packs.created.single.name, '周末出行');
    expect(packs.created.single.items, ['bank']);
    await tester.pump(AppToast.duration);
  });

  testWidgets('system back, scrim and close protect selections until discard', (
    tester,
  ) async {
    final packs = await start(tester, name: '长' * 20);
    expect(find.byType(DraftPencil).hitTestable(), findsOneWidget);
    await tap(tester, find.text('手机'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(input, findsOneWidget);
    await tap(tester, close);
    await tap(tester, find.text('继续创建'));
    await tap(tester, find.text('下一步'));
    expect(find.text('已选中1项'), findsOneWidget);
    await tap(tester, back);
    await tester.tapAt(const Offset(30, 90));
    await tester.pumpAndSettle();
    await tap(tester, find.text('放弃创建'));
    expect(packs.created, isEmpty);
    await tap(tester, add);
    expect(tester.widget<TextField>(input).controller!.text, isEmpty);
    await tap(tester, close);
    expect(find.byType(CreationSheet), findsNothing);
  });
}
