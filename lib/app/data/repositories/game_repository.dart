import 'package:get/get.dart';

import '../../core/utils/network_service.dart';
import '../../core/utils/storage_service.dart';
import '../models/game_model.dart';
import '../providers/game_provider.dart';

/// Repository for game data.
/// Implements the "cache-first" pattern for offline support.
class GameRepository {
  GameRepository({required this.provider});

  final GameProvider provider;

  StorageService get _storage => Get.find<StorageService>();
  NetworkService get _network => Get.find<NetworkService>();

  /// Get trending games with offline fallback.
  /// Strategy: Try API first, cache on success, fallback to cache on failure.
  Future<List<Game>> getTrendingGames({int page = 1}) async {
    try {
      // Check network
      if (!_network.isConnected.value) {
        return _storage.getTrendingGames();
      }

      // Fetch from API
      final games = await provider.getTrendingGames(page: page);

      // Cache for offline use (only first page)
      if (page == 1) {
        await _storage.saveTrendingGames(games);
      }

      return games;
    } on NetworkException {
      // Network error - return cached data
      return _storage.getTrendingGames();
    } catch (e) {
      // Other error - try cache, rethrow if empty
      final cached = _storage.getTrendingGames();
      if (cached.isNotEmpty) return cached;
      rethrow;
    }
  }

  /// Search games (no offline support for search)
  Future<List<Game>> searchGames(String query, {int page = 1}) async {
    return provider.searchGames(query, page: page);
  }

  /// Get game details
  Future<Game> getGameDetails(int gameId) async {
    return provider.getGameDetails(gameId);
  }

  /// Get games by genre
  Future<List<Game>> getGamesByGenre(int genreId, {int page = 1}) async {
    return provider.getGamesByGenre(genreId, page: page);
  }

  /// Get new releases
  Future<List<Game>> getNewReleases({int page = 1}) async {
    return provider.getNewReleases(page: page);
  }

  /// Get upcoming games
  Future<List<Game>> getUpcomingGames({int page = 1}) async {
    return provider.getUpcomingGames(page: page);
  }
}
