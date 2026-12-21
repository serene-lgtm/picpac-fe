import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/app/app.dart';
import 'package:picpac_fe/features/auth/data/auth_repository.dart';
import 'package:picpac_fe/features/auth/data/session_store.dart';
import 'package:picpac_fe/features/auth/presentation/pages/login_page.dart';

void main() {
  testWidgets('Android shows the bundled artwork for two seconds offline', (
    tester,
  ) async {
    final store = _Store();
    final client = _RecordingClient();
    await HttpOverrides.runZoned(() async {
      await tester.pumpWidget(PicpacApp(sessionStore: store));
      expect(tester.binding.sendFramesToEngine, isTrue);
      final artwork = find.image(const AssetImage('assets/launch-screen.png'));
      expect(tester.widget<Image>(artwork).fit, BoxFit.cover);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('跳过'), findsNothing);

      store.session.complete(null);
      await tester.pump(const Duration(milliseconds: 1999));
      expect(artwork, findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
      await tester.pump(const Duration(milliseconds: 1));
      expect(artwork, findsNothing);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(client.requests, isEmpty);
    }, createHttpClient: (_) => client);
  });

  testWidgets(
    'iOS keeps the native artwork even if session restoration fails',
    (tester) async {
      final store = _Store();
      await tester.pumpWidget(PicpacApp(sessionStore: store));
      store.session.completeError(StateError('unavailable'));
      await tester.pump(const Duration(milliseconds: 1999));
      expect(tester.binding.sendFramesToEngine, isFalse);
      await tester.pump(const Duration(milliseconds: 1));
      expect(tester.binding.sendFramesToEngine, isTrue);
      expect(find.byType(LoginPage), findsOneWidget);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets('a slow session read does not start another two-second wait', (
    tester,
  ) async {
    final store = _Store();
    await tester.pumpWidget(PicpacApp(sessionStore: store));
    await tester.pump(const Duration(seconds: 3));
    expect(find.byType(LoginPage), findsNothing);
    store.session.complete(null);
    await tester.pump();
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
