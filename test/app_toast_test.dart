import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/features/items/data/item_repository.dart';
import 'package:picpac_fe/features/packs/data/pack.dart';
import 'package:picpac_fe/features/packs/data/pack_repository.dart';
import 'package:picpac_fe/features/packs/presentation/pages/create_pack_page.dart';
import 'package:picpac_fe/shared/widgets/app_toast.dart';

void main() {
  testWidgets('pack rename keeps the sheet on failure and confirms retry', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final packs = _PackRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: PackDetailPage(
          pack: packs.pack,
          items: const [],
          packRepository: packs,
          itemRepository: _UnusedItemRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pumpAndSettle();
    await tester.tap(find.text('修改套组名'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '周末出行');

    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(find.text('保存失败，请稍后重试'), findsOneWidget);
    expect(find.text('周末出行'), findsOneWidget);
    expect(find.text('修改成功'), findsNothing);
    _expectToastStyle(tester, const Offset(195, 422));

    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(packs.pack.name, '周末出行');
    expect(find.text('修改套组名'), findsNothing);
    expect(find.text('保存失败，请稍后重试'), findsNothing);
    expect(find.text('修改成功'), findsOneWidget);
    _expectToastStyle(tester, const Offset(195, 422));

    await tester.pump(AppToast.duration);
    expect(find.byType(AppToast), findsNothing);
  });

  testWidgets('toast stays centered over a sheet with a keyboard inset', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    tester.view.viewInsets = const FakeViewPadding(bottom: 270);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                builder: (context) => TextButton(
                  onPressed: () => AppToast.show(context, '验证码已发送'),
                  child: const Text('发送'),
                ),
              ),
              child: const Text('打开'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('发送'));
    await tester.pump();
    _expectToastStyle(tester, const Offset(160, 284), width: 272);
    await tester.pump(AppToast.duration);
    expect(find.text('验证码已发送'), findsNothing);
  });
}

void _expectToastStyle(
  WidgetTester tester,
  Offset center, {
  double width = 320,
}) {
  final surface = find.descendant(
    of: find.byType(AppToast),
    matching: find.byType(DecoratedBox),
  );
  expect(tester.getCenter(surface), center);
  expect(tester.getSize(surface), Size(width, 44));
  final decoration =
      tester.widget<DecoratedBox>(surface).decoration as BoxDecoration;
  expect(decoration.color, const Color(0xCC000000));
}

class _PackRepository implements PackRepository {
  var pack = const Pack(id: 'pack', name: '旧套组');
  var _fail = true;

  @override
  Future<Pack> getPack(String packId) async => pack;

  @override
  Future<Pack> updatePackProfile({
    required String packId,
    required String name,
    String description = '',
  }) async {
    if (_fail) {
      _fail = false;
      throw StateError('Save failed');
    }
    return pack = Pack(id: packId, name: name, description: description);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedItemRepository implements ItemRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
