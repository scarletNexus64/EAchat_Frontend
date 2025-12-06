import 'package:get/get.dart';
import 'package:dio/dio.dart' as dio;
import 'package:flutter/foundation.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/data/core/api_constants.dart';

class ApiProvider extends GetxService {
  late dio.Dio _dio;
  final TempStorageService _tempStorage = Get.find<TempStorageService>();

  // Base URL for your API (using existing ApiConstants)
  String get baseUrl {
    return ApiConstants.baseUrl
        .replaceAll('/api', ''); // Remove /api suffix for base URL
  }

  @override
  void onInit() {
    super.onInit();
    _dio = dio.Dio(dio.BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));

    // Add interceptors
    _dio.interceptors.add(dio.InterceptorsWrapper(
      onRequest: (options, handler) {
        // Add auth token if available
        final token = _tempStorage.getAuthToken();
        if (token != null) {
          options.headers['Authorization'] = 'Token $token';
          if (kDebugMode) {
            print('🔐 TOKEN ENVOYÉ: Token $token');
          }
        } else {
          if (kDebugMode) {
            print('⚠️ AUCUN TOKEN TROUVÉ');
          }
        }

        if (kDebugMode) {
          print('🌐 REQUEST[${options.method}] => PATH: ${options.path}');
          print('📋 HEADERS: ${options.headers}');
        }
        return handler.next(options);
      },
      onResponse: (response, handler) {
        if (kDebugMode) {
          print(
              '✅ RESPONSE[${response.statusCode}] => PATH: ${response.requestOptions.path}');
        }
        return handler.next(response);
      },
      onError: (dio.DioException error, handler) {
        if (kDebugMode) {
          print(
              '❌ ERROR[${error.response?.statusCode}] => PATH: ${error.requestOptions.path}');
        }
        return handler.next(error);
      },
    ));
  }

  // GET request
  Future<Response> get(String path,
      {Map<String, dynamic>? queryParameters}) async {
    try {
      final response = await _dio.get(
        path,
        queryParameters: queryParameters,
      );
      return _handleResponse(response);
    } on dio.DioException catch (e) {
      return _handleError(e);
    }
  }

  // POST request
  Future<Response> post(String path, dynamic data,
      {Map<String, dynamic>? queryParameters}) async {
    try {
      final response = await _dio.post(
        path,
        data: data,
        queryParameters: queryParameters,
      );
      return _handleResponse(response);
    } on dio.DioException catch (e) {
      return _handleError(e);
    }
  }

  // PUT request
  Future<Response> put(String path, dynamic data,
      {Map<String, dynamic>? queryParameters}) async {
    try {
      final response = await _dio.put(
        path,
        data: data,
        queryParameters: queryParameters,
      );
      return _handleResponse(response);
    } on dio.DioException catch (e) {
      return _handleError(e);
    }
  }

  // DELETE request
  Future<Response> delete(String path,
      {Map<String, dynamic>? queryParameters}) async {
    try {
      final response = await _dio.delete(
        path,
        queryParameters: queryParameters,
      );
      return _handleResponse(response);
    } on dio.DioException catch (e) {
      return _handleError(e);
    }
  }

  // Handle successful response
  Response _handleResponse(dio.Response response) {
    return Response(
      body: response.data,
      statusCode: response.statusCode,
      statusText: response.statusMessage,
      headers: response.headers.map
          .map((key, value) => MapEntry(key, value.join(','))),
    );
  }

  // Handle error response
  Response _handleError(dio.DioException error) {
    if (error.response != null) {
      return Response(
        body: error.response?.data,
        statusCode: error.response?.statusCode,
        statusText: error.response?.statusMessage,
        headers: error.response?.headers.map
            .map((key, value) => MapEntry(key, value.join(','))),
      );
    } else {
      // Network error or timeout
      return Response(
        body: {'error': error.message ?? 'Network error'},
        statusCode: 0,
        statusText: error.message,
      );
    }
  }
}
