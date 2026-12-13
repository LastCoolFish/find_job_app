import 'package:dio/dio.dart';
import 'package:find_job_app/core/network/ApiClient.dart';

class RegistrationEmailCode {
  const RegistrationEmailCode({
    required this.id,
    required this.expiresAt,
    required this.resendAfter,
  });

  final String id;
  final DateTime expiresAt;
  final DateTime resendAfter;
}

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._client);

  final ApiClient _client;

  Future<RegistrationEmailCode> requestRegistrationCode(String email) async {
    final response = await _client.dio.post<Map<String, dynamic>>(
      '/auth/registration/email-code',
      data: {'email': email},
    );
    final data = response.data!;
    return RegistrationEmailCode(
      id: data['email_verification_id'] as String,
      expiresAt: DateTime.parse(data['expires_at'] as String),
      resendAfter: DateTime.parse(data['resend_after'] as String),
    );
  }

  Future<void> register({
    required String email,
    required String password,
    required String verificationId,
    required String code,
  }) async {
    await _client.dio.post<void>(
      '/users',
      data: {
        'email': email,
        'password': password,
        'email_verification_id': verificationId,
        'code': code,
      },
    );
  }

  static DateTime? retryAfter(DioException error) {
    final header = error.response?.headers.value('retry-after');
    final seconds = int.tryParse(header ?? '');
    if (seconds == null || seconds <= 0) return null;
    return DateTime.now().add(Duration(seconds: seconds));
  }
}
