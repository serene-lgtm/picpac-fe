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

void main() {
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
