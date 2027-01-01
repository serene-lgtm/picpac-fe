import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/app/theme.dart';
import 'package:picpac_fe/features/checklists/data/checklist.dart';
import 'package:picpac_fe/features/checklists/data/checklist_repository.dart';
import 'package:picpac_fe/features/checklists/presentation/pages/checklist_detail_page.dart';
import 'package:picpac_fe/features/items/data/item.dart';
import 'package:picpac_fe/features/items/data/item_repository.dart';
import 'package:picpac_fe/features/items/presentation/widgets/item_removal_view.dart';
import 'package:picpac_fe/features/items/presentation/widgets/item_shared_widgets.dart';
import 'package:picpac_fe/features/packs/data/pack.dart';
import 'package:picpac_fe/features/packs/data/pack_repository.dart';
import 'package:picpac_fe/features/packs/presentation/pages/create_pack_page.dart';
import 'package:picpac_fe/shared/widgets/app_toast.dart';

const _names = {
  'camera': '相机',
  'charger': '充电器',
  'headphones': '耳机',
  'thermos': '保温杯',
  'toothbrush': '牙刷',
};

class _Data extends Fake
    implements ItemRepository, PackRepository, ChecklistRepository {
  final items = [
    for (final entry in _names.entries)
      Item(
        id: entry.key,
        name: entry.value,
        iconUrl: '/item_icons/test/${entry.key}.webp',
      ),
  ];
  final removed = <String>[];
  Completer<void>? pending;

  @override
  Future<List<Item>> listItems({
    String? q,
    String? userId,
    String? categoryId,
  }) async => items;

  Pack get pack => Pack(id: 'pack', name: '周末出行', items: _names.keys.toList());

  @override
  Future<Pack> getPack(String packId) async => pack;

  Checklist get checklist => Checklist(
    id: 'cl',
    name: '周末出行',
    targetDate: '2026-12-26',
    items: [
      for (final id in _names.keys)
        if (!removed.contains('line-$id'))
          ChecklistLineItem(
            id: 'line-$id',
            referenceType: 'item',
            referenceId: id,
            status: id == 'thermos' || id == 'toothbrush'
                ? 'checked'
                : 'unchecked',
          ),
    ],
  );

  @override
  Future<Checklist> getChecklist(String checklistId) async => checklist;

  @override
  Future<Checklist> removeLineItems({
    required String checklistId,
    required List<String> lineItemIds,
  }) async {
    removed.addAll(lineItemIds);
    await pending?.future;
    return checklist;
  }
}

void main() {
  late _Data data;

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> open(
    WidgetTester tester, {
    bool pack = false,
    Size size = const Size(390, 844),
  }) async {
    data = _Data();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: PicpacTheme.light(),
        home: pack
            ? PackDetailPage(
                pack: data.pack,
                items: data.items,
                packRepository: data,
                itemRepository: data,
              )
            : ChecklistDetailPage(
                checklist: data.checklist,
                checklistRepository: data,
                itemRepository: data,
                packRepository: data,
              ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void checkFooter(WidgetTester tester, int count) {
    final cancel = find.widgetWithText(TextButton, '取消');
    final confirm = find.widgetWithText(FilledButton, '确认移除($count)');
    final left = tester.getRect(cancel);
    final right = tester.getRect(confirm);
    expect(left.width, right.width);
    expect(right.left - left.right, 12);
    expect(left.center.dy, right.center.dy);
    expect(tester.getCenter(find.text('取消')), left.center);
    final label = tester.getCenter(find.text('确认移除($count)'));
    expect(label.dx, closeTo(right.center.dx, .5));
    expect(label.dy, closeTo(right.center.dy, .5));
    expect(
      tester.widget<FilledButton>(confirm).style!.backgroundColor!.resolve({}),
      const Color(0xFFFF4D49),
    );
  }

  testWidgets('two-digit removal count stays centered on a narrow screen', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: PicpacTheme.light(),
        home: ItemRemovalView(
          entries: [
            for (var i = 0; i < 10; i++) RemovalEntry(id: '$i', name: '物品$i'),
          ],
          contextLabel: '随身物品',
          contextIcon: Icons.inventory_2_outlined,
          sectionTitle: '套组物品',
          gradientColors: const [Color(0xFF48B3AF), Color(0xFFA7E399)],
          onCancel: () {},
          onRemove: (_) async {},
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      final name = find.text('物品$i');
      await tester.scrollUntilVisible(name, 100);
      await tap(tester, name);
    }
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    checkFooter(tester, 10);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'pending removal locks the selection and prevents a second submit',
    (tester) async {
      await open(tester);
      data.pending = Completer<void>();
      await tap(tester, find.text('移除'));
      await tap(tester, find.text('充电器'));
      await tap(tester, find.text('确认移除(1)'));
      await tap(tester, find.text('移除'));
      final button = find.widgetWithText(FilledButton, '移除中…');
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      await tap(tester, find.text('耳机'));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('已选 1 项'), findsOneWidget);
      data.pending!.complete();
      await tester.pumpAndSettle();
      expect(data.removed, ['line-charger']);
      expect(find.text('已完成 2/4 项'), findsOneWidget);
      await tester.pump(AppToast.duration);
    },
  );

  for (final pack in [false, true]) {
    testWidgets(
      'removal uses leading minus buttons and back cancels, pack=$pack',
      (tester) async {
        await open(tester, pack: pack);
        if (!pack) {
          expect(find.text('已完成 2/5 项'), findsOneWidget);
          expect(
            tester.getCenter(find.byType(ItemSelectionCircle).first).dx,
            greaterThan(tester.getTopRight(find.text('相机')).dx),
          );
        }
        await tap(tester, find.text('移除'));
        expect(find.text('选择要移除的物品'), findsOneWidget);
        expect(find.byType(ItemSelectionCircle), findsNothing);
        expect(find.text('已选 0 项'), findsOneWidget);
        checkFooter(tester, 0);
        await tap(tester, find.text('充电器'));
        checkFooter(tester, 1);
        await tap(tester, find.text('耳机'));
        expect(find.text('已选 2 项'), findsOneWidget);
        checkFooter(tester, 2);
        final selected = find.byIcon(Icons.remove_rounded);
        expect(selected, findsNWidgets(2));
        expect(
          tester.getCenter(selected.first).dx,
          lessThan(tester.getTopLeft(find.text('充电器')).dx),
        );
        expect(
          tester
              .widget<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator),
              )
              .value,
          0.4,
        );
        await tap(tester, selected.first);
        expect(find.text('已选 1 项'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('周末出行'), findsOneWidget);
        expect(data.removed, isEmpty);
        if (!pack) expect(find.text('已完成 2/5 项'), findsOneWidget);
      },
    );
  }

  testWidgets(
    'filtering retains selections and sends line IDs without toggling completion',
    (tester) async {
      await open(tester, size: const Size(320, 568));
      await tap(tester, find.text('移除'));
      await tap(tester, find.text('相机'));
      await tap(tester, find.byIcon(Icons.search_rounded));
      await tester.enterText(find.byType(TextField), '牙');
      await tester.pumpAndSettle();
      expect(find.text('相机'), findsNothing);
      expect(
        tester.widget<Text>(find.text('牙刷')).style!.decoration,
        TextDecoration.lineThrough,
      );
      await tap(tester, find.text('牙刷'));
      await tap(tester, find.text('确认移除(2)'));
      await tap(
        tester,
        find.descendant(of: find.byType(Dialog), matching: find.text('取消')),
      );
      expect(data.removed, isEmpty);
      expect(find.text('已选 2 项'), findsOneWidget);
      await tap(tester, find.text('确认移除(2)'));
      await tap(tester, find.text('移除'));
      expect(data.removed, ['line-camera', 'line-toothbrush']);
      expect(find.text('已完成 1/3 项'), findsOneWidget);
      expect(find.text('移除成功'), findsOneWidget);
      await tester.pump(AppToast.duration);
    },
  );
}
