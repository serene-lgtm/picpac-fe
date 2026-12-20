import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/core/network/api_client.dart';
import 'package:picpac_fe/core/network/api_exception.dart';
import 'package:picpac_fe/features/items/data/item.dart';
import 'package:picpac_fe/features/items/data/item_repository.dart';

void main() {
  test('authenticated repository resolves icons and posts only keys', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    final base = 'http://127.0.0.1:${server.port}';
    final repo = ApiItemRepository(
      ApiClient(baseUrl: base, accessTokenProvider: () => 'token'),
    );
    final requests = server.take(2).asyncMap((request) async {
      expect(
        request.headers.value(HttpHeaders.authorizationHeader),
        'Bearer token',
      );
      request.response.headers.contentType = ContentType.json;
      if (request.method == 'GET') {
        expect(request.uri.path, '/api/v1/preset-items');
        request.response.write(
          '{"groups":[{"category_key":"document","category_name":"证件","items":[{"key":"passport","name":"护照","icon_url":"/passport.webp"}]}]}',
        );
      } else {
        expect(request.method, 'POST');
        expect(request.uri.path, '/api/v1/preset-items/import');
        expect(jsonDecode(await utf8.decodeStream(request)), {
          'item_keys': ['passport'],
        });
        request.response.write('{"created_count":1}');
      }
      await request.response.close();
    }).drain<void>();
    final group = (await repo.listPresetItems()).single;
    expect(group.categoryName, '证件');
    expect(group.items.single.iconUrl, '$base/passport.webp');
    expect(await repo.importPresetItems([group.items.single.key]), 1);
    await requests;
  });

  test('getItem reads wrapped item response image URL', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final port = server.port;
    addTearDown(server.close);

    unawaited(
      server.first.then((request) async {
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(
            '{"item":{"id":"item-1","name":"抹茶鸭",'
            '"source_image_url":"/uploads/item-1.png"}}',
          );
        await request.response.close();
      }),
    );

    final repository = ApiItemRepository(
      ApiClient(baseUrl: 'http://localhost:$port'),
    );

    final item = await repository.getItem('item-1');

    expect(item.name, '抹茶鸭');
    expect(item.bestImageUrl, 'http://localhost:$port/uploads/item-1.png');
  });

  test('generateItemDrafts posts text and reads draft items', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);

    late Uri requestUri;
    late Map<String, dynamic> requestBody;
    final requestDone = Completer<void>();
    unawaited(
      server.first.then((request) async {
        requestUri = request.uri;
        requestBody =
            jsonDecode(await utf8.decodeStream(request))
                as Map<String, dynamic>;
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(
            '{"draft_items":[{"name":"手机","category_id":"category-1",'
            '"category_key":"electronics","category_name":"电子产品"}]}',
          );
        await request.response.close();
        requestDone.complete();
      }),
    );

    final repository = ApiItemRepository(
      ApiClient(baseUrl: 'http://localhost:${server.port}'),
    );

    final drafts = await repository.generateItemDrafts(' 手机、相机 ');
    await requestDone.future;

    expect(requestUri.path, '/api/v1/ai/item-drafts');
    expect(requestBody, {'text': '手机、相机'});
    expect(drafts, hasLength(1));
    expect(drafts.single.name, '手机');
    expect(drafts.single.categoryId, 'category-1');
    expect(drafts.single.categoryName, '电子产品');
  });

  test('generateItemDrafts preserves the daily limit status', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    final response = server.first.then((request) async {
      await request.drain<void>();
      request.response
        ..statusCode = HttpStatus.tooManyRequests
        ..headers.contentType = ContentType.json
        ..write('{"error":"item draft daily limit reached"}');
      await request.response.close();
    });
    final repository = ApiItemRepository(
      ApiClient(baseUrl: 'http://127.0.0.1:${server.port}'),
    );
    await expectLater(
      repository.generateItemDrafts('手机'),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 429)),
    );
    await response;
  });

  test('batchCreateItems posts drafts and reads created items', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);

    late Uri requestUri;
    late Map<String, dynamic> requestBody;
    final requestDone = Completer<void>();
    unawaited(
      server.first.then((request) async {
        requestUri = request.uri;
        requestBody =
            jsonDecode(await utf8.decodeStream(request))
                as Map<String, dynamic>;
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(
            '{"items":[{"id":"item-1","name":"手机",'
            '"category_id":"category-1","category_key":"electronics",'
            '"category_name":"电子产品"}]}',
          );
        await request.response.close();
        requestDone.complete();
      }),
    );

    final repository = ApiItemRepository(
      ApiClient(baseUrl: 'http://localhost:${server.port}'),
    );

    final items = await repository.batchCreateItems(const [
      ItemDraft(name: '手机', description: '备用机', categoryId: 'category-1'),
    ]);
    await requestDone.future;

    expect(requestUri.path, '/api/v1/item/batch');
    expect(requestBody, {
      'items': [
        {'name': '手机', 'description': '备用机', 'category_id': 'category-1'},
      ],
    });
    expect(items, hasLength(1));
    expect(items.single.id, 'item-1');
    expect(items.single.categoryName, '电子产品');
  });
}
