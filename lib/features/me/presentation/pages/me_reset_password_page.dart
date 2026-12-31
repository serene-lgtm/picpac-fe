import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/typography.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../shared/widgets/module_top_bar.dart';
import '../../../auth/data/auth_error_message.dart';
import '../../../auth/data/auth_repository.dart';
import '../../../auth/data/password_rules.dart';
import '../../../auth/presentation/controllers/sms_code_controller.dart';
import '../../../auth/presentation/controllers/sms_verification_cooldown.dart';
import '../../../auth/presentation/widgets/password_field.dart';
import '../../../auth/presentation/widgets/password_requirements.dart';
import '../../data/me_repository.dart';
import '../widgets/me_common_widgets.dart';
import 'me_session_scope.dart';

class MeResetPasswordPage extends StatefulWidget {
  const MeResetPasswordPage({
    super.key,
    required this.meRepository,
    required this.authRepository,
    required this.phone,
  });

  final MeRepository meRepository;
  final AuthRepository authRepository;
  final String phone;

  @override
  State<MeResetPasswordPage> createState() => _MeResetPasswordPageState();
}

class _MeResetPasswordPageState extends State<MeResetPasswordPage> {
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  final _code = TextEditingController();
  late final _phone = TextEditingController(
    text: _validPhone(widget.phone) ? widget.phone.trim() : '',
  );
  late final _sms = SmsCodeController(widget.authRepository)
    ..updatePhone(_phone.text)
    ..addListener(_smsChanged);
  late final _verification = SmsVerificationCooldown()
    ..addListener(_smsChanged);
  int get _wait => _verification.remaining(_phone.text);
  void _smsChanged() => setState(() {});
  VoidCallback? _dismissToast;
  bool _saving = false;
  bool _reset = false;

  static bool _validPhone(String value) =>
      RegExp(r'^(\+86)?1[3-9][0-9]{9}$').hasMatch(value.trim());
  bool get _knownPhone => _validPhone(widget.phone);
  bool get _valid =>
      _wait == 0 &&
      _validPhone(_phone.text) &&
      RegExp(r'^[0-9]{6}$').hasMatch(_code.text) &&
      PasswordRules(_password.text).isValid &&
      _password.text == _confirmation.text;

  @override
  void dispose() {
    _verification.dispose();
    _sms.dispose();
    _password.dispose();
    _confirmation.dispose();
    _code.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _showToast(String message, {bool success = false}) {
    _dismissToast = AppToast.show(context, message, success: success);
  }

  Future<void> _sendCode() async {
    if (_saving || !_validPhone(_phone.text) || !_sms.canSend) return;
    try {
      if (await _sms.sendCode() && mounted) {
        _showToast('验证码已发送', success: true);
      }
    } on ApiException catch (error) {
      if (mounted) _showToast(authErrorMessage(error));
    } catch (_) {
      if (mounted) _showToast('发送失败，请检查网络后重试');
    }
  }

  Future<void> _save() async {
    if (!_valid || _saving || _sms.isSending) return;
    final session = MeSessionScope.of(context);
    final navigator = Navigator.of(context);
    FocusScope.of(context).unfocus();
    _dismissToast?.call();
    setState(() => _saving = true);
    try {
      await widget.meRepository.resetPassword(
        phone: _phone.text.trim(),
        code: _code.text,
        newPassword: _password.text,
      );
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        _verification.record(_phone.text, error);
        _showToast(_resetError(error));
      }
      return;
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        _showToast('重置失败，请检查网络后重试');
      }
      return;
    }
    if (!mounted) return;
    _sms.removeListener(_smsChanged);
    _password.clear();
    _confirmation.clear();
    _code.clear();
    setState(() => _reset = true);
    _showToast('修改成功', success: true);
    await Future<void>.delayed(AppToast.duration);
    // The reset endpoint already revoked refresh tokens; clear local credentials.
    await session.passwordChanged();
    if (navigator.mounted) navigator.popUntil((route) => route.isFirst);
  }

  String _resetError(ApiException error) => switch (error.statusCode) {
    400 => '重置失败，请检查手机号、验证码和密码，新密码不能与旧密码相同',
    403 => '请确认手机号属于当前账号，且账号未被禁用',
    404 => '账号不存在或尚未设置密码，请返回账号安全页检查',
    409 => '密码已发生变化，请重新获取验证码后重试',
    502 => '短信验证服务暂时不可用，请稍后重试',
    500 => '重置失败，请重新获取验证码后重试',
    _ => authErrorMessage(error),
  };

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: MeGradientScaffold(
      child: Column(
        children: [
          ModuleTopBar(
            title: '重置密码',
            foregroundColor: Colors.white,
            leading: Icons.chevron_left_rounded,
            onLeadingTap: _saving
                ? null
                : () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                6,
                16,
                24 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                _panel([
                  _label('新密码'),
                  PasswordField(
                    controller: _password,
                    textInputAction: TextInputAction.next,
                    hintText: '请输入新密码',
                    enabled: !_saving,
                    onChanged: (_) => setState(() {}),
                  ),
                  PasswordRequirements(value: _password.text, panel: true),
                  const SizedBox(height: 18),
                  _label('确认新密码'),
                  PasswordField(
                    controller: _confirmation,
                    textInputAction: TextInputAction.next,
                    hintText: '请再次输入新密码',
                    enabled: !_saving,
                    onChanged: (_) => setState(() {}),
                  ),
                  if (_confirmation.text.isNotEmpty &&
                      _confirmation.text != _password.text)
                    Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        '两次输入的密码不一致',
                        style: PicpacTypography.caption.copyWith(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ]),
                const SizedBox(height: 16),
                _panel([
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, color: meTeal, size: 20),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '将向绑定手机号发送 6 位验证码以验证您的身份，验证通过后可直接设置新密码。',
                          style: PicpacTypography.caption,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (_knownPhone)
                    InputDecorator(
                      decoration: _decoration('', Icons.phone_iphone_rounded),
                      child: Text(_maskedPhone, style: PicpacTypography.body),
                    )
                  else
                    TextField(
                      key: const ValueKey('reset-phone'),
                      controller: _phone,
                      textInputAction: TextInputAction.next,
                      enabled: !_saving && !_sms.isSending,
                      keyboardType: TextInputType.phone,
                      onChanged: (_) {
                        _sms.updatePhone(_phone.text);
                        _code.clear();
                        setState(() {});
                      },
                      decoration: _decoration(
                        '请输入当前账号完整手机号',
                        Icons.phone_iphone_rounded,
                      ),
                    ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const ValueKey('reset-code'),
                    controller: _code,
                    textInputAction: TextInputAction.done,
                    enabled: !_saving,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    onChanged: (_) => setState(() {}),
                    decoration:
                        _decoration(
                          '输入 6 位验证码',
                          Icons.lock_outline_rounded,
                        ).copyWith(
                          suffixIcon: TextButton(
                            onPressed:
                                !_saving &&
                                    _sms.canSend &&
                                    _validPhone(_phone.text)
                                ? _sendCode
                                : null,
                            child: Text(
                              _sms.isSending
                                  ? '发送中…'
                                  : _sms.dailyLimited
                                  ? '今日已达上限'
                                  : _sms.remainingSeconds > 0
                                  ? '${_sms.remainingSeconds}s 后重发'
                                  : '发送验证码',
                              style: PicpacTypography.label,
                            ),
                          ),
                        ),
                  ),
                ]),
                const SizedBox(height: 16),
                MePrimaryButton(
                  label: _wait > 0 ? '${_wait}s 后重试' : '确认重置',
                  onPressed: _valid && !_sms.isSending && !_saving
                      ? _save
                      : null,
                  loading: _saving && !_reset,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  String get _maskedPhone {
    final phone = _phone.text.trim().replaceFirst(RegExp(r'^\+86'), '');
    return '+86 ${phone.substring(0, 3)}****${phone.substring(7)}';
  }

  Widget _panel(List<Widget> children) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xAFFFFFFF),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 8),
    child: Text(text, style: PicpacTypography.label.copyWith(color: meText)),
  );

  InputDecoration _decoration(String hint, IconData icon) => InputDecoration(
    hintText: hint,
    hintStyle: PicpacTypography.hint,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    prefixIcon: Icon(icon, size: 19, color: const Color(0xFF8D969C)),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
  );
}
