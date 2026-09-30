import 'package:flutter/foundation.dart';

enum AppEnvironment {
  development,
  staging,
  production,
  demo;

  static AppEnvironment fromString(String value) {
    return AppEnvironment.values.firstWhere(
      (environment) => environment.name == value,
      orElse: () => AppEnvironment.development,
    );
  }
}

final class AppConfig {
  const AppConfig({required this.environment, required this.apiBaseUrl});

  final AppEnvironment environment;
  final String apiBaseUrl;

  bool get isDemo => environment == AppEnvironment.demo;

  bool get isProduction => environment == AppEnvironment.production;

  static String _resolveDefaultBaseUrl() {
    const fromEnv = String.fromEnvironment('API_BASE_URL');
    if (fromEnv.isNotEmpty) {
      return fromEnv;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000/api/v1';
    }
    return 'http://localhost:3000/api/v1';
  }

  static final AppConfig current = AppConfig(
    environment: AppEnvironment.fromString(
      const String.fromEnvironment('APP_ENV', defaultValue: 'development'),
    ),
    apiBaseUrl: _resolveDefaultBaseUrl(),
  );
}
