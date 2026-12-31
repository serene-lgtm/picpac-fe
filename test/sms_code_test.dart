import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/core/network/api_exception.dart';
import 'package:picpac_fe/features/auth/data/auth_repository.dart';
import 'package:picpac_fe/features/auth/presentation/controllers/sms_code_controller.dart';
import 'package:picpac_fe/features/auth/presentation/pages/login_page.dart';
import 'package:picpac_fe/features/me/data/me_repository.dart';
import 'package:picpac_fe/features/me/presentation/pages/me_reset_password_page.dart';

import 'password_flows_test.dart' as helpers;

class _Auth implements AuthRepository {
  final calls = <String>[];
  final checks = <String>[];

  @override
  Future<AuthSession> loginWithPhone({
    required String phone,
    required String code,
  }) async {
    checks.add(phone);
    throw ApiException(
      '{"error":"phone code verification too frequently"}',
      statusCode: 429,
      retryAfter: const Duration(seconds: 10),
    );
  }

  ApiException? error;
  Completer<void>? pending;

  @override
  Future<void> sendPhoneCode(String phone) async {
    calls.add(phone);
    if (error != null) throw error!;
    await pending?.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Me implements MeRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const phone = '13800138000';
  const other = '13900139000';

  testWidgets(
    'duplicate taps and late replies cannot change a different number',
    (tester) async {
      final auth = _Auth()..pending = Completer<void>();
      final controller = SmsCodeController(auth)..updatePhone(phone);
      addTearDown(controller.dispose);
      final result = controller.sendCode();
      expect(await controller.sendCode(), isFalse);
      controller.updatePhone(other);
      auth.pending!.complete();
      expect(await result, isFalse);
      expect(controller.canSend, isTrue);
      expect(auth.calls, [phone]);
      controller.updatePhone('+86$phone');
      expect(controller.remainingSeconds, 60);
      await tester.pump(const Duration(seconds: 60));
      expect(controller.canSend, isTrue);
    },
  );

  testWidgets('login respects Retry-After and allows editing during cooldown', (
    tester,
  ) async {
    helpers.size(tester, 320);
    final auth = _Auth()
      ..error = ApiException(
        '{"error":"phone code send too frequently"}',
        statusCode: 429,
        retryAfter: const Duration(seconds: 42),
      );
    await tester.pumpWidget(
      helpers.app(LoginPage(authRepository: auth, onLogin: (_) {})),
    );
    final field = find.byType(TextField).first;
    await tester.enterText(field, phone);
    await tester.pump();
    await tester.tap(find.text('获取验证码'));
    await tester.pump();
    expect(find.text('42s'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('32s'), findsOneWidget);
    await tester.enterText(field, other);
    await tester.pump();
    expect(find.text('获取验证码'), findsOneWidget);
    await tester.enterText(field, phone);
    await tester.pump();
    expect(find.text('32s'), findsOneWidget);
    await tester.pump(const Duration(seconds: 32));
    expect(find.text('获取验证码'), findsOneWidget);
    expect(auth.calls, [phone]);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'verification cooldown follows the phone and leaves SMS and password available',
    (tester) async {
      helpers.size(tester, 320);
      final auth = _Auth();
      await tester.pumpWidget(
        helpers.app(LoginPage(authRepository: auth, onLogin: (_) {})),
      );
      final field = find.byType(TextField).first;
      await tester.enterText(field, phone);
      await tester.enterText(find.byType(TextField).last, '123456');
      await tester.pump();
      await tester.ensureVisible(find.text('登录 / 注册'));
      await tester.tap(find.text('登录 / 注册'));
      await tester.pump();
      expect(find.text('验证码尝试次数过多，请稍后再试'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, '10s 后重试'))
            .onPressed,
        isNull,
      );
      await tester.ensureVisible(find.text('获取验证码'));
      await tester.tap(find.text('获取验证码'));
      await tester.pump();
      expect(auth.calls, [phone]);
      expect(find.text('60s'), findsOneWidget);
      await tester.enterText(field, other);
      await tester.pump();
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, '登录 / 注册'))
            .onPressed,
        isNotNull,
      );
      await tester.enterText(field, phone);
      await tester.pump();
      expect(find.text('10s 后重试'), findsOneWidget);
      await tester.ensureVisible(find.text('密码登录'));
      await tester.tap(find.text('密码登录'));
      await tester.pump();
      await tester.enterText(find.byType(TextField).last, 'TestPassword');
      await tester.pump();
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, '登录'))
            .onPressed,
        isNotNull,
      );
      await tester.tap(find.text('验证码登录'));
      await tester.pump();
      expect(find.text('10s 后重试'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('50s'), findsOneWidget);
      expect(find.text('123456'), findsOneWidget);
      expect(find.text('验证码尝试次数过多，请稍后再试'), findsNothing);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, '登录 / 注册'))
            .onPressed,
        isNotNull,
      );
      expect(auth.checks, [phone]);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('daily denial shows a short label and no huge countdown', (
    tester,
  ) async {
    helpers.size(tester, 320);
    final auth = _Auth()
      ..error = ApiException(
        '{"error":"phone code daily limit reached"}',
        statusCode: 429,
        retryAfter: const Duration(hours: 10),
      );
    await tester.pumpWidget(
      helpers.app(LoginPage(authRepository: auth, onLogin: (_) {})),
    );
    await tester.enterText(find.byType(TextField).first, phone);
    await tester.pump();
    await tester.tap(find.text('获取验证码'));
    await tester.pump();
    expect(find.text('今日已达上限'), findsOneWidget);
    expect(find.text('今日验证码发送次数已达上限，请明日再试'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(hours: 10));
    expect(find.text('今日验证码发送次数已达上限，请明日再试'), findsNothing);
    expect(find.text('获取验证码'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('reset keeps the existing session on 503 and waits on 429', (
    tester,
  ) async {
    helpers.size(tester);
    final auth = _Auth()
      ..error = ApiException(
        '{"error":"sms service unavailable"}',
        statusCode: 503,
      );
    await tester.pumpWidget(
      helpers.app(
        MeResetPasswordPage(
          authRepository: auth,
          meRepository: _Me(),
          phone: phone,
        ),
      ),
    );
    final send = find.text('发送验证码');
    await tester.ensureVisible(send);
    await tester.tap(send);
    await tester.pump();
    expect(find.text('短信服务暂时不可用，请稍后再试'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    auth.error = ApiException(
      '{"error":"phone code send too frequently"}',
      statusCode: 429,
      retryAfter: const Duration(seconds: 18),
    );
    await tester.tap(send);
    await tester.pump();
    expect(find.text('18s 后重发'), findsOneWidget);
    await tester.pump(const Duration(seconds: 18));
    expect(send, findsOneWidget);
    expect(auth.calls, [phone, phone]);
    await tester.pumpWidget(const SizedBox());
  });
}
