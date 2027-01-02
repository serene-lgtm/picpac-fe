import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/app/app.dart';
import 'package:picpac_fe/features/auth/data/auth_repository.dart';
import 'package:picpac_fe/features/auth/data/session_store.dart';
import 'package:picpac_fe/features/items/data/item.dart';
import 'package:picpac_fe/features/items/data/item_repository.dart';
import 'package:picpac_fe/features/packs/data/pack.dart';
import 'package:picpac_fe/features/packs/data/pack_repository.dart';
import 'package:picpac_fe/features/packs/presentation/pages/create_pack_page.dart';
import 'package:picpac_fe/shared/widgets/creation_sheet.dart';
import 'package:picpac_fe/shared/widgets/module_floating_add_button.dart';

class _Data extends Fake
    implements PackRepository, ItemRepository, SessionStore {
  @override
  Future<AuthSession?> read() async => AuthSession.fromJson({});

  @override
  Future<List<ItemCategory>> listCategories() async {
    await Future<void>.delayed(const Duration(milliseconds: 70));
    return const [ItemCategory(id: '1', key: '1', name: '电子产品')];
  }

  @override
  Future<List<Item>> listItems({
    String? userId,
    String? q,
    String? categoryId,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    return [
      for (int i = 0; i < 30; i++)
        Item(
          id: '$i',
          name: '手机$i',
          iconUrl: 'https://example.invalid/item_icons/preset/phone.webp',
        ),
    ];
  }

  @override
  Future<List<Pack>> listPacks({String? userId, String? q}) async => [
    for (int i = 0; i < 6; i++) Pack(id: '$i', name: '套组$i', items: ['1', '2']),
  ];
}

void main() {
  testWidgets(
    'iOS pack transition with a closing keyboard',
    (tester) async {
      final repo = _Data();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(402, 874);
      tester.view.viewPadding = const FakeViewPadding(top: 62, bottom: 34);
      tester.view.padding = const FakeViewPadding(top: 62, bottom: 34);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        PicpacApp(
          sessionStore: repo,
          itemRepository: repo,
          packRepository: repo,
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('套组'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ModuleFloatingAddButton));
      await tester.pumpAndSettle();
      final sheet = find.byType(CreationSheet, skipOffstage: false);
      final picker = find.byType(PackItemPickerPage, skipOffstage: false);
      // Exercise the same widget-tree reassembly used by Flutter hot reload.
      Future<void> reassemble() async {
        final done = tester.binding.reassembleApplication();
        await tester.pump();
        await done;
        expect(tester.takeException(), isNull);
      }

      for (final input in ['typed', 'composing', 'selected', 'reload']) {
        tester.view.viewInsets = const FakeViewPadding(bottom: 350);
        tester.view.padding = const FakeViewPadding(top: 62);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), '出行');
        if (input == 'composing') {
          tester.testTextInput.updateEditingValue(
            const TextEditingValue(
              text: '出行',
              selection: TextSelection.collapsed(offset: 2),
              composing: TextRange(start: 0, end: 2),
            ),
          );
        }
        await tester.pump();
        if (input == 'selected') {
          await tester.longPress(find.byType(TextField));
          await tester.pumpAndSettle();
        }
        if (input == 'reload') await reassemble();
        await tester.tap(find.text('下一步'));
        await tester.pump();
        expect(sheet, findsOneWidget);
        expect(picker, findsOneWidget);
        for (int i = 0; i < 22; i++) {
          tester.view.viewInsets = FakeViewPadding(bottom: (21 - i) * 16);
          await tester.pump(const Duration(milliseconds: 12));
          if (input == 'reload' && i == 8) await reassemble();
          expect(sheet, findsOneWidget);
          expect(picker, findsOneWidget);
        }
        tester.view.padding = const FakeViewPadding(top: 62, bottom: 34);
        await tester.pumpAndSettle();
        expect(find.byType(PackItemPickerPage), findsOneWidget);
        expect(find.text('出行'), findsOneWidget);
        if (input == 'reload') {
          await tester.enterText(find.byType(TextField), '手机');
          await reassemble();
          expect(find.text('手机'), findsOneWidget);
        }
        await tester.tap(find.byIcon(Icons.chevron_left_rounded));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
        expect(sheet, findsOneWidget);
        expect(find.byType(CreationSheet), findsOneWidget);
        expect(picker, findsOneWidget);
        await tester.pumpAndSettle();
        expect(find.byType(CreationSheet), findsOneWidget);
        expect(find.text('已选 0 件物品'), findsOneWidget);
      }
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );
}
