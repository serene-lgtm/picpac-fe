import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/features/items/data/item.dart';
import 'package:picpac_fe/features/items/data/item_repository.dart';
import 'package:picpac_fe/features/items/presentation/widgets/item_removal_tile.dart';
import 'package:picpac_fe/features/packs/data/pack.dart';
import 'package:picpac_fe/features/packs/data/pack_repository.dart';
import 'package:picpac_fe/features/packs/presentation/pages/create_pack_page.dart';
import 'package:picpac_fe/shared/widgets/app_toast.dart';
import 'package:picpac_fe/shared/widgets/draft_pencil.dart';

const _items = [
  Item(id: 'passport', name: '护照'),
  Item(id: 'charger', name: '充电器'),
];

void main() {
  Future<void> openPack(WidgetTester tester, _Packs packs) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: PackDetailPage(
          pack: packs.pack,
          items: _items,
          packRepository: packs,
          itemRepository: _Items(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the existing pack picker slides in from below', (tester) async {
    await openPack(tester, _Packs());
    await tester.tap(find.text('添加'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final picker = find.byType(PackItemPickerPage);
    final position = tester.getTopLeft(picker);
    expect(position.dx, 0);
    expect(position.dy, greaterThan(0));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(picker), Offset.zero);
    expect(find.text('选择物品'), findsOneWidget);
    expect(find.byType(DraftPencil), findsNothing);
  });

  testWidgets(
    'remove selects on the detail page and retains selection on failure',
    (tester) async {
      final packs = _Packs();
      await openPack(tester, packs);
      final detail = find.byType(PackDetailPage);
      final detailState = tester.state(detail);
      final circles = find.descendant(
        of: find.byType(ItemRemovalTile),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).shape == BoxShape.circle,
        ),
      );

      await tester.tap(find.text('移除'));
      await tester.pumpAndSettle();
      expect(tester.state(detail), same(detailState));
      expect(circles, findsNWidgets(2));
      BoxDecoration indicator() =>
          tester.widget<Container>(circles.first).decoration! as BoxDecoration;
      final primary = Theme.of(
        tester.element(circles.first),
      ).colorScheme.primary;
      expect(tester.getSize(circles.first), const Size.square(22));
      expect(
        indicator().border,
        Border.all(color: primary.withValues(alpha: .55), width: 1.5),
      );
      expect(
        tester.getCenter(circles.first).dx,
        lessThan(tester.getTopLeft(find.text('护照')).dx),
      );
      expect(
        tester
            .widget<ItemRemovalTile>(find.byType(ItemRemovalTile).first)
            .selected,
        isFalse,
      );
      final empty = find.widgetWithText(FilledButton, '确认移除(0)');
      expect(tester.widget<FilledButton>(empty).onPressed, isNull);

      await tester.tap(find.text('护照'));
      await tester.pump();
      await tester.tap(find.text('取消'));
      await tester.pump();
      expect(circles, findsNothing);
      expect(packs.removeAttempts, isEmpty);

      await tester.tap(find.text('移除'));
      await tester.pump();
      await tester.tap(circles.first);
      await tester.pump();
      expect(find.byIcon(Icons.remove_rounded), findsOneWidget);
      expect(indicator().color, const Color(0xFFF7418F));
      expect(tester.getSize(circles.first), const Size.square(22));
      expect(find.text('已选 1 项'), findsOneWidget);
      final confirm = find.text('确认移除(1)');
      for (var attempt = 0; attempt < 2; attempt++) {
        await tester.tap(confirm);
        await tester.pumpAndSettle();
        expect(find.text('确认移除所选物品吗？'), findsOneWidget);
        await tester.tap(find.text('移除'));
        await tester.pumpAndSettle();
        expect(tester.state(detail), same(detailState));
        if (attempt == 0) {
          expect(find.text('移除失败，请稍后重试'), findsOneWidget);
          expect(
            tester
                .widget<ItemRemovalTile>(find.byType(ItemRemovalTile).first)
                .selected,
            isTrue,
          );
        }
      }
      expect(packs.removeAttempts, [
        ['passport'],
        ['passport'],
      ]);
      expect(find.text('护照'), findsNothing);
      expect(find.text('充电器'), findsOneWidget);
      expect(circles, findsNothing);
      expect(find.text('移除成功'), findsOneWidget);
      await tester.pump(AppToast.duration);
    },
  );
}

class _Packs implements PackRepository {
  var pack = const Pack(
    id: 'pack',
    name: '旅行套组',
    items: ['passport', 'charger'],
  );
  final removeAttempts = <List<String>>[];

  @override
  Future<Pack> getPack(String packId) async => pack;

  @override
  Future<Pack> removePackItems({
    required String packId,
    required List<String> itemIds,
  }) async {
    removeAttempts.add(itemIds);
    if (removeAttempts.length == 1) throw StateError('Removal failed');
    return pack = Pack(
      id: packId,
      name: pack.name,
      items: pack.items.where((id) => !itemIds.contains(id)).toList(),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Items implements ItemRepository {
  @override
  Future<List<Item>> listItems({
    String? userId,
    String? q,
    String? categoryId,
  }) async => _items;

  @override
  Future<List<ItemCategory>> listCategories() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
