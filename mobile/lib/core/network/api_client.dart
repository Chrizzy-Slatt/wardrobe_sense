import 'package:dio/dio.dart';

import '../config/app_config.dart';

final class ApiClient {
  ApiClient({
    required AppConfig config,
    List<Interceptor>? interceptors,
  }) : dio = Dio(
          BaseOptions(
            baseUrl: config.apiBaseUrl,
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 30),
            sendTimeout: const Duration(seconds: 30),
            headers: const <String, String>{
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
          ),
        ) {
    if (interceptors != null) {
      dio.interceptors.addAll(interceptors);
    }
  }

  final Dio dio;
}
