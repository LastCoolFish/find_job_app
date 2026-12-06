import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:find_job_app/core/network/ApiClient.dart';
import 'package:find_job_app/core/utils/InstallationIdStore.dart';
import 'package:find_job_app/features/auth/domain/repositories/AuthRepository.dart';
import 'package:find_job_app/firebase_options.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class PushRegistrationService {
  PushRegistrationService(this._apiClient, this._auth, this._installationIds);

  static const _deviceInfo = MethodChannel('find_job/device_info');

  final ApiClient _apiClient;
  final AuthRepository _auth;
  final InstallationIdStore _installationIds;

  Future<void> registerAfterLogin() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    try {
      final accessToken = await _auth.accessToken();
      if (accessToken == null) return;

      await Firebase.initializeApp(options: DefaultFirebaseOptions.android);
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      if (settings.authorizationStatus != AuthorizationStatus.authorized) {
        return;
      }

      // The API expects an FCM registration token. Firebase's newer
      // onRegistered callback returns a Firebase Installation ID instead.
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token == null || token.isEmpty) return;

      final installationId = await _installationIds.getOrCreate();
      final info = await _readDeviceInfo();

      // Avoid registering a device for a different session if the user left
      // the account while Firebase or the permission dialog was pending.
      if (await _auth.accessToken() != accessToken) return;

      await _apiClient.dio.post<void>(
        '/users/me/device-tokens',
        options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
        data: {
          'installation_id': installationId,
          'token': token,
          'platform': 'android',
          'device_manufacturer': info?['device_manufacturer'],
          'device_model': info?['device_model'],
          'os_version': info?['os_version'],
          'locale': info?['locale'],
          'timezone': info?['timezone'],
        },
      );
    } on DioException catch (error) {
      debugPrint(
        'Push registration request failed (${error.response?.statusCode ?? error.type.name}).',
      );
    } catch (error) {
      debugPrint('Push registration failed (${error.runtimeType}).');
    }
  }

  Future<Map<String, String>?> _readDeviceInfo() async {
    try {
      return await _deviceInfo.invokeMapMethod<String, String>('getInfo');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
