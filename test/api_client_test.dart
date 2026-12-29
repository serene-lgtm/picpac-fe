import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/core/network/api_client.dart';
import 'package:picpac_fe/core/network/api_exception.dart';

void main() {
  test(
    '429 and 503 parse decimal Retry-After without refreshing or retrying',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(server.close);
      final values = ['42', '0', '-2', '1.5', '9999999999999999999999', null];
      var calls = 0;
      server.listen((request) async {
        await request.drain<void>();
        final header = values[calls++];
        if (header != null) request.response.headers.set('Retry-After', header);
        request.response.statusCode = header == null ? 503 : 429;
        request.response.write('{"error":"test"}');
        await request.response.close();
      });
      final client = ApiClient(
        baseUrl: 'http://127.0.0.1:${server.port}',
        accessTokenProvider: () => 'test',
        onUnauthorized: () async => fail('must not refresh'),
        onSessionExpired: (_) async => fail('must not sign out'),
      );
      for (final expected in [
        const Duration(seconds: 42),
        Duration.zero,
        null,
        null,
        null,
        null,
      ]) {
        await expectLater(
          client.postJson('/api/v1/auth/phone/code', body: {}),
          throwsA(
            isA<ApiException>().having(
              (e) => e.retryAfter,
              'retryAfter',
              expected,
            ),
          ),
        );
      }
      expect(calls, values.length);
    },
  );

  test('postMultipart sends unicode fields as utf8 text parts', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);

    late String body;
    final requestDone = Completer<void>();
    unawaited(
      server.first.then((request) async {
        body = await utf8.decodeStream(request);
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write('{"id":"1","name":"抽纸"}');
        await request.response.close();
        requestDone.complete();
      }),
    );

    final client = ApiClient(baseUrl: 'http://localhost:${server.port}');
    await client.postMultipart('/api/v1/item', fields: {'name': '抽纸'});
    await requestDone.future;

    expect(body, contains('Content-Type: text/plain; charset=utf-8'));
    expect(body, contains('抽纸'));
  });

  test('postMultipart sends multiple file parts', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);

    late String body;
    final requestDone = Completer<void>();
    unawaited(
      server.first.then((request) async {
        body = await utf8.decodeStream(request);
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write('{"id":"1","name":"抽纸"}');
        await request.response.close();
        requestDone.complete();
      }),
    );

    final client = ApiClient(baseUrl: 'http://localhost:${server.port}');
    await client.postMultipart(
      '/api/v1/item',
      fields: {'name': '抽纸'},
      files: [
        MultipartFilePart(
          fieldName: 'photos',
          fileName: 'one.png',
          contentType: 'image/png',
          bytes: Future.value(utf8.encode('one')),
        ),
        MultipartFilePart(
          fieldName: 'photos',
          fileName: 'two.jpg',
          contentType: 'image/jpeg',
          bytes: Future.value(utf8.encode('two')),
        ),
      ],
    );
    await requestDone.future;

    expect(RegExp('name="photos"').allMatches(body), hasLength(2));
    expect(body, contains('filename="one.png"'));
    expect(body, contains('filename="two.jpg"'));
  });

  test('resolveUrl normalizes image URL variants', () {
    final client = ApiClient(baseUrl: 'http://localhost:9090/api');

    expect(
      client.resolveUrl('/uploads/item.png'),
      'http://localhost:9090/uploads/item.png',
    );
    expect(
      client.resolveUrl('uploads/item.png'),
      'http://localhost:9090/uploads/item.png',
    );
    expect(
      client.resolveUrl('//cdn.example.com/item.png'),
      'http://cdn.example.com/item.png',
    );
    expect(
      client.resolveUrl('cdn.example.com/item.png'),
      'https://cdn.example.com/item.png',
    );
    expect(
      client.resolveUrl('http://cdn.example.com/item.png'),
      'https://cdn.example.com/item.png',
    );
    expect(
      client.resolveUrl('http://localhost:9090/item.png'),
      'http://localhost:9090/item.png',
    );
  });
}
