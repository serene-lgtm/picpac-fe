import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/features/checklists/data/checklist.dart';
import 'package:picpac_fe/features/checklists/data/checklist_repository.dart';
import 'package:picpac_fe/features/checklists/presentation/pages/checklist_import_page.dart';
import 'package:picpac_fe/features/checklists/presentation/pages/checklist_search_page.dart';
import 'package:picpac_fe/features/items/data/item.dart';
import 'package:picpac_fe/features/items/data/item_repository.dart';
import 'package:picpac_fe/features/items/presentation/pages/item_search_page.dart';
import 'package:picpac_fe/features/me/data/me_repository.dart';
import 'package:picpac_fe/features/packs/data/pack.dart';
import 'package:picpac_fe/features/packs/data/pack_repository.dart';
import 'package:picpac_fe/features/packs/presentation/pages/create_pack_page.dart';
import 'package:picpac_fe/shared/widgets/keyboard_dismiss_region.dart';

class _Items implements ItemRepository {
  final queries = <String?>[];

  @override
  Future<List<Item>> listItems({
    String? userId,
    String? q,
    String? categoryId,
  }) async {
    queries.add(q);
    return const [Item(id: '1', name: '旅行充电器')];
  }

  @override
  Future<List<ItemCategory>> listCategories() async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Packs implements PackRepository {
  final queries = <String?>[];

  @override
  Future<List<Pack>> listPacks({String? userId, String? q}) async {
    queries.add(q);
    return [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Checklists implements ChecklistRepository {
  final queries = <String?>[];

  @override
  Future<List<Checklist>> listChecklists({String? userId, String? q}) async {
    queries.add(q);
    return [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Me implements MeRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final field = find.byType(TextField);
  for (final page in ['items', 'packs', 'checklists', 'picker', 'import']) {
    testWidgets('$page searches immediately once and dismisses the keyboard', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(393, 852);
      addTearDown(tester.view.reset);
      final items = _Items();
      final packs = _Packs();
      final checklists = _Checklists();
      final (home, queries) = switch (page) {
        'items' => (ItemSearchPage(itemRepository: items), items.queries),
        'packs' => (
          PackSearchPage(
            packRepository: packs,
            itemRepository: items,
            meRepository: _Me(),
            checklistRepository: checklists,
          ),
          packs.queries,
        ),
        'checklists' => (
          ChecklistSearchPage(
            checklistRepository: checklists,
            itemRepository: items,
            packRepository: packs,
          ),
          checklists.queries,
        ),
        'picker' => (
          PackItemPickerPage(
            packName: '周末',
            itemRepository: items,
            packRepository: packs,
          ),
          items.queries,
        ),
        _ => (
          ChecklistImportPage.add(
            checklistId: 'id',
            checklistRepository: checklists,
            itemRepository: items,
            packRepository: packs,
          ),
          items.queries,
        ),
      };
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => KeyboardDismissRegion(child: child!),
          home: home,
        ),
      );
      await tester.pumpAndSettle();
      queries.clear();
      expect(
        tester.widget<TextField>(field).textInputAction,
        TextInputAction.search,
      );
      await tester.enterText(field, '旅');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(field, ' 旅行 ');
      expect(queries, isEmpty);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
      expect(queries, ['旅行']);
      expect(tester.testTextInput.isVisible, isFalse);
      await tester.pump(const Duration(milliseconds: 400));
      expect(queries, ['旅行']);
      expect(tester.widget<TextField>(field).controller!.text, ' 旅行 ');
      if (page == 'items') expect(find.text('旅行充电器'), findsOneWidget);
      await tester.enterText(field, '充电');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
      expect(queries, ['旅行', '充电']);
      if (page == 'import') {
        await tester.enterText(field, '不要搜索');
        await tester.tap(find.text('从套组导入'));
        await tester.pump();
        packs.queries.clear();
        await tester.enterText(field, '出行');
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pump(const Duration(milliseconds: 300));
        expect(packs.queries, ['出行']);
        expect(queries, ['旅行', '充电']);
      }
    });
  }

  testWidgets('search waits for IME composition to finish', (tester) async {
    final items = _Items();
    await tester.pumpWidget(
      MaterialApp(home: ItemSearchPage(itemRepository: items)),
    );
    await tester.showKeyboard(field);
    const composing = TextEditingValue(
      text: 'chong',
      selection: TextSelection.collapsed(offset: 5),
      composing: TextRange(start: 0, end: 5),
    );
    tester.testTextInput.updateEditingValue(composing);
    await tester.pump(const Duration(milliseconds: 400));
    expect(items.queries, isEmpty);
    tester.testTextInput.updateEditingValue(
      composing.copyWith(composing: TextRange.empty),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(items.queries, ['chong']);
    await tester.enterText(field, '充电');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(items.queries, ['chong', '充电']);
  });

  testWidgets('clearing or closing search cancels pending work', (
    tester,
  ) async {
    final items = _Items();
    await tester.pumpWidget(
      MaterialApp(home: ItemSearchPage(itemRepository: items)),
    );
    await tester.enterText(field, '物品');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.cancel_rounded));
    await tester.pump(const Duration(milliseconds: 300));
    expect(items.queries, isEmpty);
    await tester.enterText(field, '物品');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 300));
    expect(items.queries, isEmpty);
  });
}
