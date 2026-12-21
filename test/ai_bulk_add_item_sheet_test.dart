import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/core/network/api_exception.dart';
import 'package:picpac_fe/features/items/data/item.dart';
import 'package:picpac_fe/features/items/data/item_repository.dart';
import 'package:picpac_fe/features/items/presentation/widgets/ai_bulk_add_item_sheet.dart';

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

void main() {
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
    expect(find.text('全部保存（12 项）'), findsOneWidget);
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
