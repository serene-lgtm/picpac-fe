import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/auth_error_message.dart';

/// Verification deadlines are independent of the SMS send cooldown.
class SmsVerificationCooldown extends ChangeNotifier {
  final _until = <String, DateTime>{};
  Timer? _timer;

  String _key(String phone) => phone.trim().replaceFirst(RegExp(r'^\+86'), '');

  int remaining(String phone) {
    final deadline = _until[_key(phone)];
    if (deadline == null) return 0;
    final us = deadline.difference(clock.now()).inMicroseconds;
    return us > 0 ? (us + 999999) ~/ 1000000 : 0;
  }

  void record(String phone, ApiException error) {
    final delay = error.retryAfter;
    if (!isVerificationLimit(error) ||
        delay == null ||
        delay <= Duration.zero) {
      return;
    }
    _until[_key(phone)] = clock.now().add(delay);
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      final now = clock.now();
      _until.removeWhere((_, deadline) => !deadline.isAfter(now));
      if (_until.isEmpty) {
        _timer?.cancel();
        _timer = null;
      }
      notifyListeners();
    });
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
