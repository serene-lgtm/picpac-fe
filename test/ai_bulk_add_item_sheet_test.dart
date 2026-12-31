import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/app/theme.dart';
import 'package:picpac_fe/app/typography.dart';
import 'package:picpac_fe/core/network/api_exception.dart';
import 'package:picpac_fe/features/items/data/item.dart';
import 'package:picpac_fe/features/items/data/item_repository.dart';
import 'package:picpac_fe/features/items/presentation/widgets/ai_bulk_add_item_sheet.dart';
import 'package:picpac_fe/features/items/presentation/widgets/item_form_sheet.dart';
import 'package:picpac_fe/features/items/presentation/widgets/item_icon_image.dart';
import 'package:picpac_fe/shared/widgets/app_toast.dart';
import 'package:picpac_fe/shared/widgets/creation_sheet.dart';
import 'package:picpac_fe/shared/widgets/creation_sheet_selector.dart';
import 'package:picpac_fe/shared/widgets/draft_pencil.dart';

class _LimitedRepository extends Fake implements ItemRepository {
  @override
  Future<List<ItemDraft>> generateItemDrafts(String text) async {
    throw ApiException(
      '{"error":"item draft daily limit reached"}',
      statusCode: 429,
    );
  }
}

class _ScenarioRepository extends Fake implements ItemRepository {
  final requests = <String>[];

  @override
  Future<List<ItemDraft>> generateItemDrafts(String text) async {
    requests.add(text);
    if (requests.length == 1) return [];
    return List.generate(12, (i) => ItemDraft(name: '旅行物品${i + 1}'));
  }
}

class _PendingRepository extends Fake implements ItemRepository {
  final result = Completer<List<ItemDraft>>();
  List<ItemDraft>? saved;

  @override
  Future<List<ItemDraft>> generateItemDrafts(String text) => result.future;

  @override
  Future<List<Item>> batchCreateItems(List<ItemDraft> drafts) async {
    saved = drafts;
    return const [];
  }
}

void main() {
  const teal = Color(0xFF48B3AF);
  Color? background(WidgetTester tester, String label) => tester
      .widget<Material>(
        find
            .ancestor(of: find.text(label), matching: find.byType(Material))
            .first,
      )
      .color;

  testWidgets('add methods use the two translucent palette surfaces', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: PicpacTheme.light(),
        home: Scaffold(
          body: AddItemMethodSheet(onManual: () {}, onAiBulk: () {}),
        ),
      ),
    );
    expect(
      background(tester, '逐一添加'),
      const Color(0xFFFEC7B4).withValues(alpha: .24),
    );
    expect(background(tester, 'AI 批量添加'), teal.withValues(alpha: .24));
    expect(
      tester.widget<Text>(find.text('逐一添加')).style,
      PicpacTypography.listTitle,
    );
    expect(
      tester.getSize(find.text('逐一添加')).height,
      tester.getSize(find.text('AI 批量添加')).height,
    );
  });

  testWidgets(
    'example selection follows input and keeps the action above the keyboard',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: PicpacTheme.light(),
          home: Scaffold(
            resizeToAvoidBottomInset: false,
            body: AiBulkAddItemSheet(
              repository: _PendingRepository(),
              categories: const [],
            ),
          ),
        ),
      );
      final submit = find.widgetWithText(FilledButton, '开始解析');
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
      expect(
        tester.getTopLeft(find.text('西藏旅行')).dy,
        tester.getTopLeft(find.text('办公必备')).dy,
      );
      await tester.tap(find.text('露营用品'));
      await tester.pumpAndSettle();
      expect(background(tester, '露营用品'), teal);
      expect(find.text('22/200'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '背包' * 110);
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpAndSettle();
      expect(background(tester, '露营用品'), isNot(teal));
      expect(find.textContaining('200/200'), findsOneWidget);
      expect(submit.hitTestable(), findsOneWidget);
      expect(tester.getBottomRight(submit).dy, lessThanOrEqualTo(844 - 320));
    },
  );

  testWidgets(
    'review supports preview, editing and confirmed removal on a narrow phone',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      final repository = _PendingRepository();
      await tester.pumpWidget(
        MaterialApp(
          theme: PicpacTheme.light(),
          home: Scaffold(
            body: AiBulkAddItemSheet(
              repository: repository,
              categories: const [],
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), '周末露营');
      await tester.pump();
      await tester.tap(find.text('开始解析'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('AI 正在解析'), findsOneWidget);
      repository.result.complete(const [
        ItemDraft(name: '露营灯', categoryId: '1', categoryName: '户外用品'),
        ItemDraft(name: '防潮垫', categoryId: '1', categoryName: '户外用品'),
      ]);
      await tester.pumpAndSettle();
      expect(find.text('共 2 件'), findsOneWidget);
      expect(find.byType(DraftPencil), findsNWidgets(2));
      final covers = find.image(const AssetImage(DefaultItemCover.tileAsset));
      expect(covers, findsNWidgets(2));
      expect(tester.getSize(covers.first), const Size.square(42));
      await tester.tap(find.text('露营灯'));
      await tester.pumpAndSettle();
      expect(find.text('查看物品'), findsOneWidget);
      expect(tester.getSize(covers.last), const Size.square(180));
      await tester.tap(find.byIcon(Icons.close_rounded).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('编辑草稿').first);
      await tester.pumpAndSettle();
      expect(find.byType(ItemFormSheet), findsOneWidget);
      expect(find.byType(CreationSheet), findsOneWidget);
      expect(find.text('编辑物品'), findsNothing);
      expect(find.text('3/20'), findsOneWidget);
      expect(find.text('0/200'), findsOneWidget);
      expect(find.text('户外用品'), findsOneWidget);
      expect(find.byTooltip('添加照片'), findsNothing);
      expect(
        tester.getSize(find.widgetWithText(FilledButton, '保存')),
        const Size(108, 48),
      );
      await tester.enterText(find.byType(TextFormField).first, '手电筒');
      await tester.ensureVisible(find.text('保存'));
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      await tester.pump(AppToast.duration);
      expect(find.text('手电筒'), findsOneWidget);
      await tester.tap(find.byTooltip('删除草稿').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('删除'));
      await tester.pumpAndSettle();
      await tester.pump(AppToast.duration);
      expect(find.text('防潮垫'), findsNothing);
      expect(find.text('全部保存（1 件）'), findsOneWidget);
    },
  );

  testWidgets(
    'draft editor cancels locally and only persists edits on batch save',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final repository = _PendingRepository();
      const untouched = ItemDraft(
        name: '护照',
        categoryId: 'doc',
        categoryName: '证件',
      );
      repository.result.complete(const [
        ItemDraft(
          name: '相机',
          description: '带相纸',
          categoryId: 'other',
          categoryName: '其他',
        ),
        untouched,
      ]);
      await tester.pumpWidget(
        MaterialApp(
          theme: PicpacTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showModalBottomSheet<List<Item>>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => AiBulkAddItemSheet(
                    repository: repository,
                    categories: const [
                      ItemCategory(
                        id: 'elec',
                        key: 'electronics',
                        name: '电子设备',
                      ),
                    ],
                  ),
                ),
                child: const Text('批量添加'),
              ),
            ),
          ),
        ),
      );
      Future<void> tap(Finder finder) async {
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap(find.text('批量添加'));
      await tester.enterText(find.byType(TextField), '相机和护照');
      await tester.pump();
      await tap(find.text('开始解析'));
      await tap(find.byTooltip('编辑草稿').first);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, '临时名称');
      await tap(find.text('返回草稿列表'));
      expect(find.text('相机'), findsOneWidget);
      expect(find.text('临时名称'), findsNothing);
      await tap(find.byTooltip('编辑草稿').first);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(find.text('带相纸'), findsOneWidget);
      await tester.enterText(fields.first, ' ');
      await tap(find.text('保存'));
      expect(find.text('请输入物品名称'), findsOneWidget);
      await tester.enterText(fields.first, '拍立得');
      await tester.enterText(fields.last, '带相纸\n备用电池');
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpAndSettle();
      expect(tester.getBottomRight(find.text('保存')).dy, lessThan(844 - 320));
      await tap(find.widgetWithText(CreationSheetSelector, '其他'));
      await tester.enterText(find.byType(TextField).last, 'elec');
      await tester.pumpAndSettle();
      await tap(find.text('电子设备').last);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tap(find.text('保存'));
      expect(find.text('草稿已更新'), findsOneWidget);
      expect(repository.saved, isNull);
      await tester.pump(AppToast.duration);
      await tap(find.text('全部保存（2 件）'));
      expect(repository.saved!.last, same(untouched));
      expect(repository.saved!.first.toJson(), {
        'name': '拍立得',
        'description': '带相纸\n备用电池',
        'category_id': 'elec',
      });
      expect(repository.saved!.first.categoryName, '电子设备');
      expect(repository.saved!.first.categoryKey, 'electronics');
      expect(find.byType(BottomSheet), findsNothing);
    },
  );

  testWidgets('empty input result can be refined and reviewed before saving', (
    tester,
  ) async {
    final repository = _ScenarioRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AiBulkAddItemSheet(
            repository: repository,
            categories: const [],
          ),
        ),
      ),
    );
    expect(find.textContaining('最多 12 件'), findsOneWidget);
    await tester.tap(find.text('常用药'));
    await tester.pump();
    expect(find.text('帮我添加一些常用药'), findsOneWidget);
    expect(repository.requests, isEmpty);
    await tester.enterText(find.byType(TextField), '帮我添加一些东西');
    await tester.pump();
    await tester.tap(find.text('开始解析'));
    await tester.pumpAndSettle();
    expect(find.textContaining('未解析出物品'), findsOneWidget);
    expect(find.text('帮我添加一些东西'), findsOneWidget);
    await tester.tap(find.text('西藏旅行'));
    await tester.pump();
    expect(find.textContaining('未解析出物品'), findsNothing);
    await tester.tap(find.text('开始解析'));
    await tester.pumpAndSettle();
    expect(repository.requests, ['帮我添加一些东西', '帮我添加去西藏旅行需要的东西']);
    expect(find.text('旅行物品1'), findsOneWidget);
    expect(find.text('全部保存（12 件）'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -1000));
    await tester.pumpAndSettle();
    expect(find.text('旅行物品12'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'daily limit keeps input and shows the limit message on a small screen',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AiBulkAddItemSheet(
              repository: _LimitedRepository(),
              categories: const [],
            ),
          ),
        ),
      );
      expect(find.textContaining('每天可解析 3 次'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '护照、手机');
      await tester.pump();
      await tester.ensureVisible(find.text('开始解析'));
      await tester.tap(find.text('开始解析'));
      await tester.pumpAndSettle();
      expect(find.text('今日批量解析已达 3 次上限，请明日再试'), findsOneWidget);
      expect(find.text('护照、手机'), findsOneWidget);
      expect(find.textContaining('HTTP 429'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
