import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/auth_repository.dart';

/// Tracks outstanding sends and absolute retry deadlines per phone on this page.
class SmsCodeController extends ChangeNotifier {
  SmsCodeController(this._repository);

  final AuthRepository _repository;
  final _deadlines = <String, ({DateTime until, bool daily})>{};
  final _pending = <String>{};
  Timer? _timer;
  String _phone = '';
  bool _disposed = false;

  bool get isSending => _pending.contains(_phone);
  bool get dailyLimited =>
      _deadlines[_phone]?.daily == true && remainingSeconds > 0;
  bool get canSend => _phone.isNotEmpty && !isSending && remainingSeconds == 0;

  int get remainingSeconds {
    final deadline = _deadlines[_phone];
    if (deadline == null) return 0;
    final us = deadline.until.difference(clock.now()).inMicroseconds;
    return us > 0 ? (us + 999999) ~/ 1000000 : 0;
  }

  void updatePhone(String value) {
    final phone = value.trim().replaceFirst(RegExp(r'^\+86'), '');
    if (_phone == phone) return;
    _phone = phone;
    _refresh();
  }

  /// Returns true only for a successful send to the still-visible phone.
  Future<bool> sendCode() async {
    if (!canSend || _disposed) return false;
    final phone = _phone;
    _pending.add(phone);
    notifyListeners();
    try {
      await _repository.sendPhoneCode(phone);
      _wait(phone, const Duration(seconds: 60));
      return !_disposed && phone == _phone;
    } catch (error) {
      if (error is ApiException && error.statusCode == 429) {
        final delay = error.retryAfter;
        if (delay != null && delay > Duration.zero) {
          _wait(
            phone,
            delay,
            daily: error.serverError == 'phone code daily limit reached',
          );
        }
      }
      if (_disposed || phone != _phone) return false;
      rethrow;
    } finally {
      _pending.remove(phone);
      if (!_disposed && phone == _phone) _refresh();
    }
  }

  void _wait(String phone, Duration delay, {bool daily = false}) {
    if (!_disposed) {
      _deadlines[phone] = (until: clock.now().add(delay), daily: daily);
    }
  }

  void _refresh() {
    _timer?.cancel();
    final now = clock.now();
    _deadlines.removeWhere((_, deadline) => !deadline.until.isAfter(now));
    final deadline = _deadlines[_phone];
    if (deadline != null) {
      final delay = deadline.daily
          ? deadline.until.difference(now)
          : const Duration(seconds: 1);
      _timer = Timer(delay, _refresh);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
