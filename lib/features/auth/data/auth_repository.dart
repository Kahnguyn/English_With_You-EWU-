import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_setup.dart';
import '../../../core/utils/server_error.dart';

/// Wraps Supabase Auth. Screens and providers never call `client.auth` themselves.
class AuthRepository {
  AuthRepository(this._auth);

  final GoTrueClient _auth;

  Session? get currentSession => _auth.currentSession;

  /// Emits the new session (null after sign-out) on every auth change.
  Stream<Session?> sessionChanges() => _auth.onAuthStateChange.map((e) => e.session);

  /// Returns false when the project requires email confirmation (no session yet).
  Future<bool> signUp({required String email, required String password, required String displayName}) async {
    final res = await _auth.signUp(
      email: email,
      password: password,
      data: {'display_name': displayName}, // read by the handle_new_user trigger
    );
    return res.session != null;
  }

  Future<void> signIn({required String email, required String password}) =>
      _auth.signInWithPassword(email: email, password: password);

  Future<void> signOut() => _auth.signOut();

  /// Emails a 6-digit code (the "Reset password" template must use {{ .Token }}).
  Future<void> sendResetCode(String email) => _auth.resetPasswordForEmail(email);

  /// Checks the emailed code. A valid code signs the user in, so [changePassword] can follow.
  Future<void> verifyResetCode({required String email, required String code}) =>
      _auth.verifyOTP(email: email, token: code, type: OtpType.recovery);

  Future<void> changePassword(String newPassword) => _auth.updateUser(UserAttributes(password: newPassword));
}

final authRepositoryProvider =
    Provider<AuthRepository>((ref) => AuthRepository(ref.watch(supabaseClientProvider).auth));

/// Turns any auth error into a short Vietnamese sentence for the user.
String authErrorMessage(Object error) {
  // Máy chủ trả lời mã 5xx cũng là AuthRetryableFetchException, nhưng không phải lỗi mạng.
  if (error is AuthRetryableFetchException && isServerError(error)) {
    return 'Máy chủ báo lỗi, thử lại sau.';
  }
  if (error is SocketException || error is AuthRetryableFetchException) {
    return 'Không có kết nối mạng. Kiểm tra mạng rồi thử lại.';
  }
  if (error is AuthException) {
    switch (error.code) {
      case 'invalid_credentials':
        return 'Email hoặc mật khẩu không đúng.';
      case 'user_already_exists':
      case 'email_exists':
        return 'Email này đã được đăng ký.';
      case 'email_not_confirmed':
        return 'Email chưa được xác nhận. Mở email và bấm liên kết xác nhận trước.';
      case 'weak_password':
        return 'Mật khẩu quá yếu, hãy chọn mật khẩu dài hơn.';
      case 'same_password':
        return 'Mật khẩu mới phải khác mật khẩu cũ.';
      case 'otp_expired':
        return 'Mã không đúng hoặc đã hết hạn.';
      case 'email_address_invalid':
        return 'Email không hợp lệ.';
      case 'over_email_send_rate_limit':
      case 'over_request_rate_limit':
        return 'Bạn thao tác quá nhiều lần. Đợi vài phút rồi thử lại.';
    }
  }
  return 'Đã có lỗi xảy ra. Vui lòng thử lại.';
}
