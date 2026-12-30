import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/app/theme.dart';
import 'package:picpac_fe/app/typography.dart';
import 'package:picpac_fe/features/checklists/presentation/widgets/checklist_meta_sheet.dart';
import 'package:picpac_fe/features/checklists/presentation/widgets/checklist_theme.dart';
import 'package:picpac_fe/features/items/data/item.dart';
import 'package:picpac_fe/features/items/presentation/widgets/add_item_sheet.dart';
import 'package:picpac_fe/shared/widgets/keyboard_dismiss_region.dart';

Future<void> openSheet(
  WidgetTester tester,
  Widget sheet, {
  double scale = 1,
  Size size = const Size(390, 844),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: PicpacTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: KeyboardDismissRegion(child: child!),
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              useSafeArea: true,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => sheet,
            ),
            child: const Text('打开'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('打开'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'footer reaches the screen or keyboard edge and protects actions',
    (tester) async {
      tester.view.padding = const FakeViewPadding(bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(bottom: 34);
      await openSheet(
        tester,
        ChecklistMetaSheet(title: '新增清单', submitLabel: '下一步', onSubmit: (_) {}),
      );
      final footer = find.byWidgetPredicate(
        (widget) =>
            widget is ColoredBox && widget.color == const Color(0xFFFFF7F9),
      );
      final next = find.widgetWithText(FilledButton, '下一步');
      final bounds = tester.getRect(footer);
      expect(bounds.bottomLeft, const Offset(0, 844));
      expect(bounds.bottomRight, const Offset(390, 844));
      expect(tester.getBottomRight(next).dy, lessThanOrEqualTo(844 - 34));

      tester.view.padding = FakeViewPadding.zero;
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpAndSettle();
      expect(tester.getBottomRight(footer), const Offset(390, 524));
      expect(tester.getBottomRight(next).dy, 524 - 16);
      expect(next.hitTestable(), findsOneWidget);
    },
  );

  testWidgets('checklist enforces grapheme limits and keeps date optional', (
    tester,
  ) async {
    ChecklistDraft? draft;
    await openSheet(
      tester,
      ChecklistMetaSheet(
        title: '新增清单',
        submitLabel: '下一步',
        onSubmit: (result) => draft = result,
      ),
    );
    expect(find.text('清单名称 *'), findsOneWidget);
    expect(find.text('选择日期'), findsOneWidget);
    expect(find.text('0/20'), findsOneWidget);
    expect(find.text('0/200'), findsOneWidget);
    final name = find.byType(TextField).first;
    final description = find.byType(TextField).last;
    expect(tester.widget<TextField>(name).style, PicpacTypography.listTitle);
    expect(tester.widget<TextField>(description).style, PicpacTypography.body);
    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).first)
          .focusNode
          .hasFocus,
      isTrue,
    );
    await tester.tap(find.text('下一步'));
    await tester.pumpAndSettle();
    expect(draft, isNull);
    expect(find.text('请输入清单名称'), findsOneWidget);
    await tester.enterText(name, '👨‍👩‍👧‍👦' * 21);
    await tester.enterText(description, '雪' * 201);
    await tester.pumpAndSettle();
    expect(find.text('20/20 · 已达字数上限'), findsOneWidget);
    expect(find.text('200/200 · 已达字数上限'), findsOneWidget);
    await tester.tap(find.text('下一步'));
    await tester.pumpAndSettle();
    expect(draft!.name, '👨‍👩‍👧‍👦' * 20);
    expect(draft!.description, '雪' * 200);
    expect(draft!.targetDate, checklistApiDate(DateTime.now()));
    expect(tester.takeException(), isNull);
  });

  testWidgets('manual item keeps the draft through photo and category menus', (
    tester,
  ) async {
    var saves = 0;
    await openSheet(
      tester,
      AddItemSheet(
        categories: const [
          ItemCategory(id: '1', key: 'electronics', name: '电子产品'),
          ItemCategory(id: '2', key: 'other', name: '其他'),
        ],
        popOnSubmit: false,
        onSubmit: (name, categoryId, description, photos) async {
          saves++;
          return Item(id: '1', name: name);
        },
      ),
    );
    expect(find.text('照片 0/6'), findsOneWidget);
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(find.text('请输入物品名称'), findsOneWidget);
    expect(find.text('请选择分类'), findsOneWidget);
    expect(saves, 0);
    await tester.enterText(find.byType(TextField).first, '拍立得');
    await tester.enterText(find.byType(TextField).last, '相纸\n电池');
    await tester.tap(find.byTooltip('添加照片'));
    await tester.pumpAndSettle();
    expect(find.text('从相册选择'), findsOneWidget);
    expect(find.text('拍照'), findsOneWidget);
    await tester.tapAt(const Offset(20, 50));
    await tester.pumpAndSettle();
    await tester.tap(find.text('选择分类 *'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 340);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'elec');
    await tester.pumpAndSettle();
    expect(find.text('其他'), findsNothing);
    expect(find.text('电子产品').hitTestable(), findsOneWidget);
    await tester.tap(find.text('电子产品'));
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(find.text('请选择分类'), findsNothing);
    expect(find.text('选择分类 *'), findsNothing);
    expect(find.text('拍立得'), findsOneWidget);
    expect(find.text('相纸\n电池'), findsOneWidget);
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(saves, 1);
  });

  for (final scale in [1.0, 1.6]) {
    testWidgets('small phone fits long text and footer at scale $scale', (
      tester,
    ) async {
      await openSheet(
        tester,
        AddItemSheet(
          onSubmit: (_, _, _, _) async => throw StateError('invalid'),
        ),
        scale: scale,
        size: const Size(320, 568),
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.enterText(find.byType(TextField).first, '物' * 20);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('保存'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(find.text('请选择分类'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
