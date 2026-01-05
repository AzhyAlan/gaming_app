import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../data/models/game_model.dart';
import '../../../data/models/library_item_model.dart';
import '../../../data/repositories/game_repository.dart';
import '../../../data/repositories/library_repository.dart';

/// Controller for Game Detail screen.
class GameDetailController extends GetxController {
  GameDetailController({
    required this.gameRepository,
    required this.libraryRepository,
  });

  final GameRepository gameRepository;
  final LibraryRepository libraryRepository;

  // ═══════════════════════════════════════════════════════════════
  // OBSERVABLE STATE
  // ═══════════════════════════════════════════════════════════════

  final Rx<Game?> game = Rx<Game?>(null);
  final RxBool isLoading = true.obs;
  final RxBool isAddingToLibrary = false.obs;
  final RxBool isInLibrary = false.obs;
  final Rx<LibraryItem?> libraryItem = Rx<LibraryItem?>(null);
  final RxString errorMessage = ''.obs;

  // ═══════════════════════════════════════════════════════════════
  // LIFECYCLE
  // ═══════════════════════════════════════════════════════════════

  @override
  void onInit() {
    super.onInit();
    _loadGame();
  }

  // ═══════════════════════════════════════════════════════════════
  // PRIVATE METHODS
  // ═══════════════════════════════════════════════════════════════

  void _loadGame() {
    final args = Get.arguments as Map<String, dynamic>?;

    if (args == null) {
      errorMessage.value = 'No game data provided';
      isLoading.value = false;
      return;
    }

    // Check if game was passed directly
    if (args.containsKey('game') && args['game'] != null) {
      game.value = args['game'] as Game;
      _checkLibraryStatus();
      isLoading.value = false;

      // Fetch full details in background
      _fetchGameDetails(args['gameId'] as int);
    } else if (args.containsKey('gameId')) {
      _fetchGameDetails(args['gameId'] as int);
    }
  }

  Future<void> _fetchGameDetails(int gameId) async {
    try {
      final fetchedGame = await gameRepository.getGameDetails(gameId);
      game.value = fetchedGame;
      _checkLibraryStatus();
    } catch (e) {
      if (game.value == null) {
        errorMessage.value = 'Failed to load game details';
      }
    } finally {
      isLoading.value = false;
    }
  }

  void _checkLibraryStatus() {
    if (game.value != null) {
      isInLibrary.value = libraryRepository.isInLibrary(game.value!.id);
      libraryItem.value = libraryRepository.getLibraryItem(game.value!.id);
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // PUBLIC METHODS
  // ═══════════════════════════════════════════════════════════════

  /// Add game to library with selected status
  Future<void> addToLibrary(GameStatus status) async {
    if (game.value == null) return;

    isAddingToLibrary.value = true;

    try {
      final item = await libraryRepository.addToLibrary(
        gameId: game.value!.id,
        gameName: game.value!.name,
        gameImage: game.value!.backgroundImage,
        status: status,
      );

      isInLibrary.value = true;
      libraryItem.value = item;

      Get.snackbar(
        'Added to Library! 🎮',
        '${game.value!.name} added to ${status.displayName}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.shade400,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to add to library',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade400,
        colorText: Colors.white,
      );
    } finally {
      isAddingToLibrary.value = false;
    }
  }

  /// Show add to library dialog
  void showAddToLibraryDialog() {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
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
            const SizedBox(height: 20),
            const Text(
              'Add to Library',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              game.value?.name ?? '',
              style: TextStyle(color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            _buildStatusOption(
              GameStatus.playing,
              Icons.play_circle_outline,
              'I\'m playing this now',
            ),
            _buildStatusOption(
              GameStatus.backlog,
              Icons.bookmark_outline,
              'Add to my backlog',
            ),
            _buildStatusOption(
              GameStatus.completed,
              Icons.check_circle_outline,
              'I\'ve already completed it',
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusOption(GameStatus status, IconData icon, String subtitle) {
    return ListTile(
      leading: Icon(icon, size: 28),
      title: Text(status.displayName),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      onTap: () {
        Get.back();
        addToLibrary(status);
      },
    );
  }

  /// Retry loading
  void retry() {
    isLoading.value = true;
    errorMessage.value = '';
    _loadGame();
  }
}
