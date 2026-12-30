import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/app/theme.dart';
import 'package:picpac_fe/features/checklists/data/checklist.dart';
import 'package:picpac_fe/features/checklists/data/checklist_repository.dart';
import 'package:picpac_fe/features/items/data/item.dart';
import 'package:picpac_fe/features/items/data/item_repository.dart';
import 'package:picpac_fe/features/items/presentation/pages/items_page.dart';
import 'package:picpac_fe/features/me/data/me_repository.dart';
import 'package:picpac_fe/features/packs/data/pack.dart';
import 'package:picpac_fe/features/packs/data/pack_repository.dart';
import 'package:picpac_fe/shared/widgets/app_toast.dart';

class _Data
    implements
        ItemRepository,
        PackRepository,
        ChecklistRepository,
        MeRepository {
  bool deleted = false;
  bool fail = false;
  int packReads = 0;
  int checklistReads = 0;
  static const passport = Item(id: 'p', name: '护照');

  @override
  Future<List<ItemCategory>> listCategories() async => [];
  @override
  Future<List<Item>> listItems({
    String? q,
    String? userId,
    String? categoryId,
  }) async => deleted ? [] : [passport];
  @override
  Future<Item> getItem(String itemId) async => passport;
  @override
  Future<void> deleteItem(String itemId) async {
    expect(itemId, passport.id);
    if (fail) throw StateError('Failed');
    deleted = true;
  }

  @override
  Future<List<Pack>> listPacks({String? userId, String? q}) async {
    packReads++;
    return [await getPack('pack')];
  }

  @override
  Future<Pack> getPack(String packId) async =>
      Pack(id: packId, name: '雪山装备', items: deleted ? [] : ['p', 'legacy']);

  @override
  Future<List<Checklist>> listChecklists({String? userId, String? q}) async {
    checklistReads++;
    return [await getChecklist('list')];
  }

  @override
  Future<Checklist> getChecklist(String checklistId) async => Checklist(
    id: checklistId,
    name: '雪山出行',
    targetDate: '2026-12-20',
    items: [
      if (!deleted) ...const [
        ChecklistLineItem(
          id: 'a',
          referenceType: 'item',
          referenceId: 'p',
          status: 'checked',
        ),
        ChecklistLineItem(id: 'b', referenceType: 'item', referenceId: 'p'),
      ],
      const ChecklistLineItem(
        id: 'c',
        referenceType: 'snapshot',
        snapshotName: '临时雨伞',
      ),
    ],
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Data data;
  Future<void> open(WidgetTester tester) async {
    data = _Data();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(375, 667);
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

  Future<void> delete(WidgetTester tester) async {
    await tap(tester, find.text('护照').first);
    await tap(tester, find.byTooltip('删除物品'));
    expect(find.text('该物品也会从所有相关套组和清单中移除。'), findsOneWidget);
    await tap(
      tester,
      find.descendant(of: find.byType(Dialog), matching: find.text('删除')),
    );
    await tester.pump(AppToast.duration);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'cancel and failure retain item, confirmation does not query usage',
    (tester) async {
      await open(tester);
      await tap(tester, find.text('护照'));
      await tap(tester, find.byTooltip('删除物品'));
      await tap(tester, find.text('取消'));
      expect(data.deleted, isFalse);
      data.fail = true;
      await tap(tester, find.byTooltip('删除物品'));
      await tap(
        tester,
        find.descendant(of: find.byType(Dialog), matching: find.text('删除')),
      );
      expect(find.text('删除失败，请稍后重试'), findsOneWidget);
      expect(data.deleted, isFalse);
      expect(data.packReads, 0);
      expect(data.checklistReads, 0);
      await tester.pump(AppToast.duration);
    },
  );

  testWidgets(
    'deleting the last pack item clears detail, count and retained item tab',
    (tester) async {
      await open(tester);
      await tap(tester, find.text('套组'));
      expect(find.text('1 件物品'), findsOneWidget);
      await tap(tester, find.text('雪山装备'));
      await delete(tester);
      expect(find.text('护照'), findsNothing);
      expect(find.text('暂无物品'), findsNothing);
      expect(find.text('添加'), findsOneWidget);
      await tap(tester, find.byIcon(Icons.chevron_left_rounded));
      expect(find.text('0 件物品'), findsOneWidget);
      expect(find.text('暂无物品'), findsNothing);
      await tap(tester, find.text('物品'));
      expect(find.text('护照'), findsNothing);
      expect(find.text('请添加一些物品吧！'), findsOneWidget);
    },
  );

  testWidgets('deleting in the library updates pack and checklist counts', (
    tester,
  ) async {
    await open(tester);
    await delete(tester);
    expect(find.text('护照'), findsNothing);
    await tap(tester, find.text('套组'));
    expect(find.text('0 件物品'), findsOneWidget);
    await tap(tester, find.text('清单'));
    expect(find.text('已打包 0/1 件'), findsOneWidget);
  });

  testWidgets('pack search and parent list both update after deletion', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, find.text('套组'));
    await tap(tester, find.byIcon(Icons.search_rounded));
    await tester.enterText(find.byType(TextField), '雪山');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tap(tester, find.text('雪山装备'));
    await delete(tester);
    await tap(tester, find.byIcon(Icons.chevron_left_rounded));
    expect(find.text('0件'), findsOneWidget);
    await tap(tester, find.byIcon(Icons.chevron_left_rounded));
    expect(find.text('0 件物品'), findsOneWidget);
  });

  for (final search in [false, true]) {
    testWidgets(
      'checklist removes all references and recomputes progress, search=$search',
      (tester) async {
        await open(tester);
        await tap(tester, find.text('清单'));
        expect(find.text('已打包 1/3 件'), findsOneWidget);
        await tap(tester, find.text('雪山出行'));
        if (search) {
          await tap(tester, find.byIcon(Icons.search_rounded));
        }
        await delete(tester);
        expect(find.text('护照'), findsNothing);
        expect(find.text('临时雨伞'), findsOneWidget);
        if (search) {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }
        expect(find.text('已完成 0/1 项'), findsOneWidget);
        await tap(tester, find.byIcon(Icons.chevron_left_rounded));
        expect(find.text('已打包 0/1 件'), findsOneWidget);
      },
    );
  }
}
