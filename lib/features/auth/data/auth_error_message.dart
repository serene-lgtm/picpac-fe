import '../../../core/network/api_exception.dart';

const verificationLimitMessage = '验证码尝试次数过多，请稍后再试';

bool isVerificationLimit(ApiException error) =>
    error.statusCode == 429 &&
    error.serverError == 'phone code verification too frequently';

String authErrorMessage(ApiException error) {
  if (isVerificationLimit(error)) return verificationLimitMessage;
  final message = error.serverError;
  if (error.statusCode == 429 && message == 'phone code daily limit reached') {
    return '今日验证码发送次数已达上限，请明日再试';
  }
  if (error.statusCode == 429 && message == 'phone code send too frequently') {
    return '验证码发送过于频繁，请稍后再试';
  }
  if (error.statusCode == 503 && message == 'sms service unavailable') {
    return '短信服务暂时不可用，请稍后再试';
  }
  if (error.statusCode == 502 &&
      message == 'phone verification service is unavailable') {
    return '短信验证服务暂时不可用，请稍后再试';
  }
  if (message.contains('password is locked')) {
    return '密码登录已锁定，请在 15 分钟后重试，或使用验证码登录';
  }
  if (message.contains('phone or password is invalid')) {
    return '手机号或密码错误，连续输错 5 次将锁定 15 分钟';
  }
  if (message.contains('password already setup')) return '当前账号已设置密码，请返回修改密码';
  if (message.contains('password is invalid')) return '当前密码错误，请重新输入';
  if (error.statusCode == 429) return '操作过于频繁，请稍后重试';
  if (error.statusCode == 403) return '当前账号无法执行此操作，请确认账号状态';
  if (error.statusCode == 401) return '登录凭据无效或已过期，请重新登录';
  if ((error.statusCode ?? 0) >= 500) return '服务暂时不可用，请稍后重试';
  return message;
}
