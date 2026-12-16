import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/app/app.dart';
import 'package:picpac_fe/features/auth/data/auth_repository.dart';
import 'package:picpac_fe/features/auth/data/session_store.dart';
import 'package:picpac_fe/features/auth/presentation/pages/login_page.dart';

void main() {
  testWidgets('startup only waits for local session, without HTTP or a timer', (
    tester,
  ) async {
    final store = _Store();
    final client = _RecordingClient();
    await HttpOverrides.runZoned(() async {
      await tester.pumpWidget(PicpacApp(sessionStore: store));
      expect(tester.binding.sendFramesToEngine, isFalse);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('跳过'), findsNothing);

      store.session.complete(null);
      await tester.pump();
      expect(tester.binding.sendFramesToEngine, isTrue);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(client.requests, isEmpty);
    }, createHttpClient: (_) => client);
  });

  testWidgets('session read failure releases the native splash', (
    tester,
  ) async {
    final store = _Store();
    await tester.pumpWidget(PicpacApp(sessionStore: store));
    store.session.completeError(StateError('unavailable'));
    await tester.pump();
    expect(tester.binding.sendFramesToEngine, isTrue);
    expect(find.byType(LoginPage), findsOneWidget);
  });
}

class _Store implements SessionStore {
  final session = Completer<AuthSession?>();

  @override
  Future<AuthSession?> read() => session.future;
  @override
  Future<void> clear() async {}
  @override
  Future<void> write(AuthSession session) async {}
}

class _RecordingClient implements HttpClient {
  final requests = <Uri>[];

  @override
  Future<HttpClientRequest> getUrl(Uri url) {
    requests.add(url);
    throw StateError('Unexpected startup request');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
