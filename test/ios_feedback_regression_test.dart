import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/core/network/api_client.dart';
import 'package:picpac_fe/features/auth/presentation/widgets/password_field.dart';
import 'package:picpac_fe/features/items/data/item.dart';
import 'package:picpac_fe/features/items/presentation/widgets/add_item_sheet.dart';
import 'package:picpac_fe/features/me/presentation/widgets/me_profile_widgets.dart';
import 'package:picpac_fe/shared/widgets/fullscreen_image.dart';
import 'package:picpac_fe/shared/widgets/keyboard_dismiss_region.dart';

class _RealHttp extends HttpOverrides {}

void main() {
  test(
    'concurrent expired requests refresh once and retry with new token',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final gate = Completer<void>();
      var expired = 0;
      var refreshes = 0;
      var signouts = 0;
      var token = 'old';
      server.listen((request) async {
        if (request.headers.value('authorization') == 'Bearer old') {
          expired++;
          if (expired == 2) gate.complete();
          request.response.statusCode = 401;
          request.response.write('{"error":"access token is expired"}');
        } else {
          request.response.write('{"ok":true}');
        }
        await request.response.close();
      });
      final client = ApiClient(
        httpClient: _RealHttp().createHttpClient(null),
        baseUrl: 'http://localhost:${server.port}',
        accessTokenProvider: () => token,
        onSessionExpired: (_) async {
          signouts++;
        },
        onUnauthorized: () async {
          refreshes++;
          await gate.future;
          await Future<void>.delayed(const Duration(milliseconds: 30));
          token = 'new';
          return true;
        },
      );
      final values = await Future.wait([
        client.getJson('/one'),
        client.getJson('/two'),
      ]);
      expect(values.every((value) => value['ok'] == true), isTrue);
      expect(refreshes, 1);
      expect(signouts, 0);
    },
  );
  test('transient refresh error does not sign out', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((r) async {
      r.response.statusCode = 401;
      await r.response.close();
    });
    var signouts = 0;
    final client = ApiClient(
      httpClient: _RealHttp().createHttpClient(null),
      baseUrl: 'http://localhost:${server.port}',
      accessTokenProvider: () => 'old',
      onUnauthorized: () async => throw const SocketException('offline'),
      onSessionExpired: (_) async {
        signouts++;
      },
    );
    await expectLater(
      client.getJson('/items'),
      throwsA(isA<SocketException>()),
    );
    expect(signouts, 0);
  });
  testWidgets(
    'password Done dismisses keyboard even without a submit handler',
    (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PasswordField(controller: controller, hintText: 'password'),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), 'Abc123');
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(tester.testTextInput.isVisible, isFalse);
    },
  );
  testWidgets('item form shows limits and dismisses keyboard before saving', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var saved = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AddItemSheet(
            initialItem: const Item(id: 'i', name: 'charger', categoryId: 'c'),
            categories: const [
              ItemCategory(id: 'c', key: 'electronics', name: '电子设备'),
            ],
            popOnSubmit: false,
            onSubmit: (name, category, description, photos) async {
              saved = true;
              return Item(id: 'i', name: name);
            },
          ),
        ),
      ),
    );
    await tester.enterText(
      find.byType(TextFormField).first,
      '12345678901234567890',
    );
    await tester.pump();
    expect(find.text('20/20 · 已达字数上限'), findsOneWidget);
    expect(find.text('0/200'), findsOneWidget);
    await tester.ensureVisible(find.text('保存'));
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(saved, isTrue);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets(
    'item sheet Done and blank taps dismiss the keyboard',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(430, 932);
      addTearDown(tester.view.reset);
      var saves = 0;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => KeyboardDismissRegion(child: child!),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (context) => AddItemSheet(
                    initialItem: const Item(
                      id: 'i',
                      name: '充电器',
                      categoryId: 'c',
                    ),
                    categories: const [
                      ItemCategory(id: 'c', key: 'electronics', name: '电子设备'),
                    ],
                    popOnSubmit: false,
                    onSubmit: (name, category, description, photos) async {
                      saves++;
                      return Item(id: 'i', name: name);
                    },
                  ),
                ),
                child: const Text('打开表单'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开表单'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.showKeyboard(fields.first);
      final name = tester.widget<EditableText>(
        find.descendant(of: fields.first, matching: find.byType(EditableText)),
      );
      expect(name.textInputAction, TextInputAction.done);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(tester.testTextInput.isVisible, isFalse);

      await tester.enterText(fields.first, '旅行充电器');
      await tester.tap(fields.last);
      await tester.pump();
      final description = tester.widget<EditableText>(
        find.descendant(of: fields.last, matching: find.byType(EditableText)),
      );
      expect(description.focusNode.hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
      expect(description.textInputAction, TextInputAction.newline);
      await tester.enterText(fields.last, '带 USB-C 接口');
      // Tap the space next to the photo picker.
      await tester.tapAt(
        tester.getCenter(find.text('照片 0/6')) + const Offset(100, 0),
      );
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse);
      expect(find.text('旅行充电器'), findsOneWidget);
      expect(find.text('带 USB-C 接口'), findsOneWidget);
      await tester.showKeyboard(fields.last);
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(saves, 1);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );
  testWidgets('gallery starts on selected photo and can swipe', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ImagePreview(
            sourceUrl: 'https://example.com/two.jpg',
            sourceUrls: [
              'https://example.com/one.jpg',
              'https://example.com/two.jpg',
            ],
            initialIndex: 1,
            child: Text('photos'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('photos'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(find.text('1 / 2'), findsOneWidget);
  });
  testWidgets('default avatar fullscreen survives unavailable remote image', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MeAvatar(
            avatarUrl: 'https://example.com/default.png',
            size: 80,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(MeAvatar));
    await tester.pumpAndSettle();
    expect(find.text('原图加载失败，请返回后重试'), findsNothing);
    expect(find.byTooltip('关闭原图'), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is Image && w.image is AssetImage),
      findsWidgets,
    );
  });
}
