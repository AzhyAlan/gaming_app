import 'package:get/get.dart';

import '../../../core/utils/network_service.dart';
import '../../../core/utils/storage_service.dart';
import '../../../data/models/game_model.dart';
import '../../../data/repositories/game_repository.dart';
import '../../../routes/app_routes.dart';

/// Controller for the Home screen.
class HomeController extends GetxController {
  HomeController({required this.repository});

  final GameRepository repository;

  // ═══════════════════════════════════════════════════════════════
  // OBSERVABLE STATE
  // ═══════════════════════════════════════════════════════════════

  final RxList<Game> trendingGames = <Game>[].obs;
  final RxList<Game> newReleases = <Game>[].obs;
  final RxList<Game> upcomingGames = <Game>[].obs;

  final RxBool isLoading = true.obs;
  final RxBool isLoadingNewReleases = true.obs;
  final RxBool isLoadingUpcoming = true.obs;

  final RxBool hasError = false.obs;
  final RxString errorMessage = ''.obs;
  final RxBool isOfflineMode = false.obs;

  final RxInt currentNavIndex = 0.obs;

  // ═══════════════════════════════════════════════════════════════
  // LIFECYCLE
  // ═══════════════════════════════════════════════════════════════

  @override
  void onInit() {
    super.onInit();
    _loadAllData();
  }

  // ═══════════════════════════════════════════════════════════════
  // PUBLIC METHODS
  // ═══════════════════════════════════════════════════════════════

  /// Refresh all data
  Future<void> onRefresh() async {
    await _loadAllData();
  }

  /// Navigate to game detail
  void openGameDetail(Game game) {
    Get.toNamed(
      AppRoutes.gameDetail,
      arguments: {'gameId': game.id, 'game': game},
    );
  }

  /// Navigate to search
  void openSearch() {
    Get.toNamed(AppRoutes.search);
  }

  /// Navigate to library
  void openLibrary() {
    Get.toNamed(AppRoutes.library);
  }

  /// Handle bottom navigation
  void onNavTap(int index) {
    currentNavIndex.value = index;
    switch (index) {
      case 0:
        break; // Already on home
      case 1:
        openSearch();
        break;
      case 2:
        openLibrary();
        break;
    }
  }

  /// Logout user
  Future<void> logout() async {
    final storage = Get.find<StorageService>();
    await storage.clearAll();
    Get.offAllNamed(AppRoutes.login);
  }

  // ═══════════════════════════════════════════════════════════════
  // PRIVATE METHODS
  // ═══════════════════════════════════════════════════════════════

  Future<void> _loadAllData() async {
    isOfflineMode.value = !Get.find<NetworkService>().isConnected.value;

    await Future.wait([
      _fetchTrendingGames(),
      _fetchNewReleases(),
      _fetchUpcomingGames(),
    ]);
  }

  Future<void> _fetchTrendingGames() async {
    isLoading.value = true;
    hasError.value = false;

    try {
      final games = await repository.getTrendingGames();
      trendingGames.assignAll(games);
    } on NetworkException catch (e) {
      _handleOfflineMode(e.message);
    } catch (e) {
      hasError.value = true;
      errorMessage.value = 'Failed to load trending games';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _fetchNewReleases() async {
    isLoadingNewReleases.value = true;

    try {
      final games = await repository.getNewReleases();
      newReleases.assignAll(games);
    } catch (e) {
      // Silently fail for secondary sections
    } finally {
      isLoadingNewReleases.value = false;
    }
  }

  Future<void> _fetchUpcomingGames() async {
    isLoadingUpcoming.value = true;

    try {
      final games = await repository.getUpcomingGames();
      upcomingGames.assignAll(games);
    } catch (e) {
      // Silently fail for secondary sections
    } finally {
      isLoadingUpcoming.value = false;
    }
  }

  void _handleOfflineMode(String message) {
    isOfflineMode.value = true;

    // Load cached data
    final storage = Get.find<StorageService>();
    final cachedGames = storage.getTrendingGames();

    if (cachedGames.isNotEmpty) {
      trendingGames.assignAll(cachedGames);
      Get.snackbar(
        'Offline Mode',
        'Showing cached data. Pull to refresh when online.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } else {
      hasError.value = true;
      errorMessage.value = message;
    }
  }
}
