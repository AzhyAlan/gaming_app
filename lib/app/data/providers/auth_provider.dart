import 'package:dio/dio.dart';
import 'package:get/get.dart' hide Response;

import '../../core/constants/api_constants.dart';
import '../../core/utils/network_service.dart';
import '../../core/utils/storage_service.dart';
import '../models/user_model.dart';

/// Provider for authentication API calls to custom backend.
class AuthProvider {
  AuthProvider() {
    _dio = Dio(BaseOptions(
      baseUrl: ApiConstants.backendBaseUrl,
      connectTimeout: ApiConstants.connectTimeout,
      receiveTimeout: ApiConstants.receiveTimeout,
      headers: {
        'Content-Type': 'application/json',
      },
    ));

    // Add auth token interceptor
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        final storage = Get.find<StorageService>();
        final token = storage.getToken();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (error, handler) {
        if (error.response?.statusCode == 401) {
          // Token expired - clear auth data
          final storage = Get.find<StorageService>();
          storage.removeToken();
          storage.removeUser();
          Get.offAllNamed('/login');
        }
        return handler.next(error);
      },
    ));

    // Add logging
    _dio.interceptors.add(LogInterceptor(
      requestBody: true,
      responseBody: true,
      logPrint: (obj) => print('🔐 Auth API: $obj'),
    ));
  }

  late final Dio _dio;

  /// Register a new user
  Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String username,
  }) async {
    try {
      final Response<Map<String, dynamic>> response = await _dio.post(
        ApiConstants.register,
        data: {
          'email': email,
          'password': password,
          'username': username,
        },
      );

      if (response.statusCode == 201 && response.data != null) {
        return response.data!['data'] as Map<String, dynamic>;
      }

      throw const ApiException(message: 'Registration failed');
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Login user
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final Response<Map<String, dynamic>> response = await _dio.post(
        ApiConstants.login,
        data: {
          'email': email,
          'password': password,
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        return response.data!['data'] as Map<String, dynamic>;
      }

      throw const ApiException(message: 'Login failed');
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Get current user profile
  Future<User> getProfile() async {
    try {
      final Response<Map<String, dynamic>> response = await _dio.get(
        ApiConstants.profile,
      );

      if (response.statusCode == 200 && response.data != null) {
        return User.fromJson(response.data!['data'] as Map<String, dynamic>);
      }

      throw const ApiException(message: 'Failed to get profile');
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Exception _handleDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const NetworkException(
            'Connection timed out. Please check your internet.');
      case DioExceptionType.connectionError:
        return const NetworkException('No internet connection.');
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;
        final data = e.response?.data;
        String message = 'Server error';

        if (data is Map<String, dynamic> && data['message'] != null) {
          message = data['message'] as String;
        }

        if (statusCode == 401) {
          return ApiException(message: message, statusCode: 401);
        } else if (statusCode == 400) {
          return ApiException(message: message, statusCode: 400);
        } else if (statusCode == 409) {
          return ApiException(message: 'Email already exists', statusCode: 409);
        }
        return ApiException(message: message, statusCode: statusCode);
      default:
        return ApiException(message: e.message ?? 'Unknown error');
    }
  }
}
