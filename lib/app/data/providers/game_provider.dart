import 'package:dio/dio.dart';
import 'package:get/get.dart' hide Response;

import '../../core/constants/api_constants.dart';
import '../../core/utils/network_service.dart';
import '../models/game_model.dart';

/// Provider for RAWG.io API calls.
/// Handles fetching game data from the external API.
class GameProvider {
  GameProvider() {
    _dio = Dio(BaseOptions(
      baseUrl: ApiConstants.rawgBaseUrl,
      connectTimeout: ApiConstants.connectTimeout,
      receiveTimeout: ApiConstants.receiveTimeout,
      queryParameters: {
        'key': ApiConstants.rawgApiKey,
      },
    ));

    // Add logging interceptor for debugging
    _dio.interceptors.add(LogInterceptor(
      requestBody: true,
      responseBody: true,
      logPrint: (obj) => print('🎮 RAWG API: $obj'),
    ));
  }

  late final Dio _dio;

  /// Fetch trending/popular games
  Future<List<Game>> getTrendingGames({int page = 1, int pageSize = 20}) async {
    try {
      final Response<Map<String, dynamic>> response = await _dio.get(
        '/games',
        queryParameters: {
          'ordering': '-rating',
          'page': page,
          'page_size': pageSize,
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        final List<dynamic> results =
            response.data!['results'] as List<dynamic>;
        return results
            .map((json) => Game.fromJson(json as Map<String, dynamic>))
            .toList();
      }

      throw const ApiException(message: 'Failed to fetch trending games');
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Search games by query
  Future<List<Game>> searchGames(String query, {int page = 1}) async {
    if (query.trim().isEmpty) return [];

    try {
      final Response<Map<String, dynamic>> response = await _dio.get(
        '/games',
        queryParameters: {
          'search': query,
          'page': page,
          'page_size': 20,
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        final List<dynamic> results =
            response.data!['results'] as List<dynamic>;
        return results
            .map((json) => Game.fromJson(json as Map<String, dynamic>))
            .toList();
      }

      throw const ApiException(message: 'Search failed');
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Get game details by ID
  Future<Game> getGameDetails(int gameId) async {
    try {
      final Response<Map<String, dynamic>> response = await _dio.get(
        '/games/$gameId',
      );

      if (response.statusCode == 200 && response.data != null) {
        return Game.fromJson(response.data!);
      }

      throw const ApiException(message: 'Game not found');
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Get games by genre
  Future<List<Game>> getGamesByGenre(int genreId, {int page = 1}) async {
    try {
      final Response<Map<String, dynamic>> response = await _dio.get(
        '/games',
        queryParameters: {
          'genres': genreId,
          'page': page,
          'page_size': 20,
          'ordering': '-rating',
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        final List<dynamic> results =
            response.data!['results'] as List<dynamic>;
        return results
            .map((json) => Game.fromJson(json as Map<String, dynamic>))
            .toList();
      }

      throw const ApiException(message: 'Failed to fetch games');
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Get new releases
  Future<List<Game>> getNewReleases({int page = 1}) async {
    try {
      final now = DateTime.now();
      final threeMonthsAgo = now.subtract(const Duration(days: 90));
      final dateRange = '${_formatDate(threeMonthsAgo)},${_formatDate(now)}';

      final Response<Map<String, dynamic>> response = await _dio.get(
        '/games',
        queryParameters: {
          'dates': dateRange,
          'ordering': '-released',
          'page': page,
          'page_size': 20,
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        final List<dynamic> results =
            response.data!['results'] as List<dynamic>;
        return results
            .map((json) => Game.fromJson(json as Map<String, dynamic>))
            .toList();
      }

      throw const ApiException(message: 'Failed to fetch new releases');
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Get upcoming games
  Future<List<Game>> getUpcomingGames({int page = 1}) async {
    try {
      final now = DateTime.now();
      final sixMonthsLater = now.add(const Duration(days: 180));
      final dateRange = '${_formatDate(now)},${_formatDate(sixMonthsLater)}';

      final Response<Map<String, dynamic>> response = await _dio.get(
        '/games',
        queryParameters: {
          'dates': dateRange,
          'ordering': 'released',
          'page': page,
          'page_size': 20,
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        final List<dynamic> results =
            response.data!['results'] as List<dynamic>;
        return results
            .map((json) => Game.fromJson(json as Map<String, dynamic>))
            .toList();
      }

      throw const ApiException(message: 'Failed to fetch upcoming games');
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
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
        if (statusCode == 401) {
          return const ApiException(
              message: 'Invalid API key', statusCode: 401);
        } else if (statusCode == 404) {
          return const ApiException(
              message: 'Resource not found', statusCode: 404);
        } else if (statusCode == 429) {
          return const ApiException(
              message: 'Too many requests. Please wait.', statusCode: 429);
        }
        return ApiException(message: 'Server error', statusCode: statusCode);
      default:
        return ApiException(message: e.message ?? 'Unknown error');
    }
  }
}
