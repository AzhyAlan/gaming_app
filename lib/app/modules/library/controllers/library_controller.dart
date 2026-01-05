import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/network_service.dart';
import '../../../core/utils/storage_service.dart';
import '../../../data/models/library_item_model.dart';
import '../../../data/repositories/library_repository.dart';
import '../../../routes/app_routes.dart';

/// Controller for My Library screen.
class LibraryController extends GetxController
    with GetSingleTickerProviderStateMixin {
  LibraryController({required this.repository});

  final LibraryRepository repository;

  // ═══════════════════════════════════════════════════════════════
  // TAB CONTROLLER
  // ═══════════════════════════════════════════════════════════════

  late TabController tabController;

  // ═══════════════════════════════════════════════════════════════
  // OBSERVABLE STATE
  // ═══════════════════════════════════════════════════════════════

  final RxList<LibraryItem> allItems = <LibraryItem>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isOfflineMode = false.obs;
  final RxString errorMessage = ''.obs;

  // Progress update state
  final RxMap<String, int> progressUpdates = <String, int>{}.obs;
  final RxSet<String> savingItems = <String>{}.obs;

  // ═══════════════════════════════════════════════════════════════
  // COMPUTED PROPERTIES
  // ═══════════════════════════════════════════════════════════════

  List<LibraryItem> get playingGames =>
      allItems.where((item) => item.status == GameStatus.playing).toList();

  List<LibraryItem> get completedGames =>
      allItems.where((item) => item.status == GameStatus.completed).toList();

  List<LibraryItem> get backlogGames =>
      allItems.where((item) => item.status == GameStatus.backlog).toList();

  int get totalGames => allItems.length;
  int get totalCompleted => completedGames.length;

  double get completionRate {
    if (totalGames == 0) return 0;
    return (totalCompleted / totalGames) * 100;
  }

  // ═══════════════════════════════════════════════════════════════
  // LIFECYCLE
  // ═══════════════════════════════════════════════════════════════

  @override
  void onInit() {
    super.onInit();
    tabController = TabController(length: 3, vsync: this);
    fetchLibrary();
  }

  @override
  void onClose() {
    tabController.dispose();
    super.onClose();
  }

  // ═══════════════════════════════════════════════════════════════
  // PUBLIC METHODS
  // ═══════════════════════════════════════════════════════════════

  /// Fetch user's library
  Future<void> fetchLibrary() async {
    isLoading.value = true;
    errorMessage.value = '';
    isOfflineMode.value = !Get.find<NetworkService>().isConnected.value;

    try {
      final items = await repository.getLibrary();
      allItems.assignAll(items);
    } on NetworkException catch (e) {
      _handleOfflineMode(e.message);
    } catch (e) {
      errorMessage.value = 'Failed to load library';

      // Try cached data
      final cached = Get.find<StorageService>().getLibrary();
      if (cached.isNotEmpty) {
        allItems.assignAll(cached);
        isOfflineMode.value = true;
      }
    } finally {
      isLoading.value = false;
    }
  }

  /// Refresh library
  Future<void> onRefresh() async {
    await fetchLibrary();
  }

  /// Update progress locally (for slider real-time feedback)
  void onProgressChanged(String itemId, int progress) {
    progressUpdates[itemId] = progress;
  }

  /// Save progress to backend (called on slider release)
  Future<void> saveProgress(String itemId, int progress) async {
    savingItems.add(itemId);

    try {
      final updatedItem = await repository.updateProgress(itemId, progress);

      // Update local state
      final index = allItems.indexWhere((item) => item.id == itemId);
      if (index != -1) {
        allItems[index] = updatedItem;
      }

      // Clear pending update
      progressUpdates.remove(itemId);

      // Auto-complete if 100%
      if (progress == 100) {
        await updateStatus(itemId, GameStatus.completed);
      }

      Get.snackbar(
        'Saved ✓',
        'Progress updated to $progress%',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.green.shade400,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to save progress',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade400,
        colorText: Colors.white,
      );
    } finally {
      savingItems.remove(itemId);
    }
  }

  /// Update game status
  Future<void> updateStatus(String itemId, GameStatus newStatus) async {
    try {
      final updatedItem = await repository.updateStatus(itemId, newStatus);

      final index = allItems.indexWhere((item) => item.id == itemId);
      if (index != -1) {
        allItems[index] = updatedItem;
      }

      Get.snackbar(
        'Updated',
        'Game moved to ${newStatus.displayName}',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar('Error', 'Failed to update status');
    }
  }

  /// Remove game from library
  Future<void> removeFromLibrary(String itemId) async {
    try {
      await repository.removeFromLibrary(itemId);
      allItems.removeWhere((item) => item.id == itemId);

      Get.snackbar(
        'Removed',
        'Game removed from library',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar('Error', 'Failed to remove game');
    }
  }

  /// Open game detail
  void openGameDetail(LibraryItem item) {
    Get.toNamed(
      AppRoutes.gameDetail,
      arguments: {'gameId': item.gameId},
    );
  }

  /// Show status change dialog
  void showStatusDialog(LibraryItem item) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Get.theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade400,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Change Status',
              style: Get.textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            ...GameStatus.values.map((status) {
              final isSelected = item.status == status;
              return ListTile(
                leading: Icon(
                  _getStatusIcon(status),
                  color: isSelected ? _getStatusColor(status) : null,
                ),
                title: Text(status.displayName),
                trailing: isSelected
                    ? const Icon(Icons.check, color: Colors.green)
                    : null,
                onTap: () {
                  Get.back();
                  if (!isSelected) {
                    updateStatus(item.id, status);
                  }
                },
              );
            }),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // PRIVATE METHODSColor _getStatusColor(GameStatus status) {
  // ═══════════════════════════════════════════════════════════════

  void _handleOfflineMode(String message) {
    isOfflineMode.value = true;

    final cached = Get.find<StorageService>().getLibrary();
    if (cached.isNotEmpty) {
      allItems.assignAll(cached);
      Get.snackbar(
        'Offline Mode',
        'Showing cached library',
        snackPosition: SnackPosition.BOTTOM,
      );
    } else {
      errorMessage.value = message;
    }
  }

  IconData _getStatusIcon(GameStatus status) {
    switch (status) {
      case GameStatus.playing:
        return Icons.play_circle_outline;
      case GameStatus.completed:
        return Icons.check_circle_outline;
      case GameStatus.backlog:
        return Icons.bookmark_outline;
      case GameStatus.dropped:
        return Icons.cancel_outlined;
    }
  }

  Color _getStatusColor(GameStatus status) {
    switch (status) {
      case GameStatus.playing:
        return Colors.blue;
      case GameStatus.completed:
        return Colors.green;
      case GameStatus.backlog:
        return Colors.orange;
      case GameStatus.dropped:
        return Colors.red;
    }
  }
}
