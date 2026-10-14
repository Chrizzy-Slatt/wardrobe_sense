import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'local_storage.dart';

final class SecureTokenStorage implements LocalStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(
              resetOnError: true,
            ),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  final FlutterSecureStorage _storage;

  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userIdKey = 'user_id';
  static const String _languageCodeKey = 'user_language_code';
  static const String _hasChosenLanguageKey = 'user_has_chosen_language';
  static const String _devHostKey = 'dev_custom_host';

  @override
  Future<void> initialize() async {
    // flutter_secure_storage initializes lazily; nothing to do.
  }

  @override
  Future<void> clear() async {
    await _storage.deleteAll();
  }

  @override
  Future<void> close() async {
    // No-op for secure storage.
  }

  Future<String?> getAccessToken() {
    return _storage.read(key: _accessTokenKey);
  }

  Future<void> setAccessToken(String token) {
    return _storage.write(key: _accessTokenKey, value: token);
  }

  Future<void> deleteAccessToken() {
    return _storage.delete(key: _accessTokenKey);
  }

  Future<String?> getRefreshToken() {
    return _storage.read(key: _refreshTokenKey);
  }

  Future<void> setRefreshToken(String token) {
    return _storage.write(key: _refreshTokenKey, value: token);
  }

  Future<void> deleteRefreshToken() {
    return _storage.delete(key: _refreshTokenKey);
  }

  Future<String?> getUserId() {
    return _storage.read(key: _userIdKey);
  }

  Future<void> setUserId(String userId) {
    return _storage.write(key: _userIdKey, value: userId);
  }

  Future<void> deleteUserId() {
    return _storage.delete(key: _userIdKey);
  }

  Future<void> storeSession({
    required String accessToken,
    required String refreshToken,
    required String userId,
  }) async {
    await Future.wait([
      setAccessToken(accessToken),
      setRefreshToken(refreshToken),
      setUserId(userId),
    ]);
  }

  Future<void> clearSession() async {
    await Future.wait([
      deleteAccessToken(),
      deleteRefreshToken(),
      deleteUserId(),
    ]);
  }

  Future<bool> hasSession() async {
    final accessToken = await getAccessToken();
    final refreshToken = await getRefreshToken();

    return accessToken != null && refreshToken != null;
  }

  Future<String?> getLanguageCode() {
    return _storage.read(key: _languageCodeKey);
  }

  Future<void> setLanguageCode(String code) {
    return _storage.write(key: _languageCodeKey, value: code);
  }

  Future<bool> hasChosenLanguage() async {
    final value = await _storage.read(key: _hasChosenLanguageKey);
    return value == 'true';
  }

  Future<void> setHasChosenLanguage(bool chosen) {
    return _storage.write(
      key: _hasChosenLanguageKey,
      value: chosen ? 'true' : 'false',
    );
  }

  Future<String?> getDevHost() {
    return _storage.read(key: _devHostKey);
  }

  Future<void> setDevHost(String? host) {
    if (host == null || host.trim().isEmpty) {
      return _storage.delete(key: _devHostKey);
    }
    return _storage.write(key: _devHostKey, value: host.trim());
  }
}
