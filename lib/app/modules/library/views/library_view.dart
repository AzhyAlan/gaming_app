import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/progress_slider.dart';
import '../../../core/widgets/shimmer_loader.dart';
import '../../../data/models/library_item_model.dart';
import '../controllers/library_controller.dart';

/// Library screen view.
class LibraryView extends GetView<LibraryController> {
  const LibraryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: Column(
        children: [
          // Stats header
          _buildStatsHeader(),

          // Tab bar
          _buildTabBar(),

          // Tab content
          Expanded(
            child: TabBarView(
              controller: controller.tabController,
              children: [
                _buildGameList(() => controller.playingGames),
                _buildGameList(() => controller.backlogGames),
                _buildGameList(() => controller.completedGames),
              ],
            ),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios),
        onPressed: () => Get.back(),
      ),
      title: const Text('My Library'),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: controller.onRefresh,
        ),
      ],
    );
  }

  Widget _buildStatsHeader() {
    return Obx(() {
      return Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.primaryColor.withOpacity(0.8),
              AppTheme.primaryLight.withOpacity(0.8),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStatItem(
              'Total',
              controller.totalGames.toString(),
              Icons.gamepad_outlined,
            ),
            Container(width: 1, height: 40, color: Colors.white30),
            _buildStatItem(
              'Completed',
              controller.totalCompleted.toString(),
              Icons.check_circle_outline,
            ),
            Container(width: 1, height: 40, color: Colors.white30),
            _buildStatItem(
              'Rate',
              '${controller.completionRate.toStringAsFixed(0)}%',
              Icons.trending_up,
            ),
          ],
        ),
      );
    });
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.8),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: controller.tabController,
        indicator: BoxDecoration(
          color: AppTheme.primaryColor,
          borderRadius: BorderRadius.circular(12),
        ),
        labelColor: Colors.white,
        unselectedLabelColor: Colors.grey.shade700,
        labelStyle: const TextStyle(fontWeight: FontWeight.w600),
        tabs: const [
          Tab(text: 'Playing'),
          Tab(text: 'Backlog'),
          Tab(text: 'Completed'),
        ],
      ),
    );
  }

  Widget _buildGameList(List<LibraryItem> Function() getItems) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const ShimmerList(itemCount: 5, itemHeight: 120);
      }

      final items = getItems();

      if (items.isEmpty) {
        return _buildEmptyState();
      }

      return RefreshIndicator(
        onRefresh: controller.onRefresh,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final item = items[index];
            return _buildLibraryCard(item);
          },
        ),
      );
    });
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.library_books_outlined,
            size: 80,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'No games here yet',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add games from the Search screen',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLibraryCard(LibraryItem item) {
    return Obx(() {
      final currentProgress =
          controller.progressUpdates[item.id] ?? item.progress;
      final isSaving = controller.savingItems.contains(item.id);

      return Container(
        decoration: BoxDecoration(
          color: Get.theme.cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            // Game info row
            InkWell(
              onTap: () => controller.openGameDetail(item),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    // Game image
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: item.gameImage != null
                          ? CachedNetworkImage(
                              imageUrl: item.gameImage!,
                              width: 70,
                              height: 90,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Container(
                                width: 70,
                                height: 90,
                                color: Colors.grey.shade300,
                              ),
                            )
                          : Container(
                              width: 70,
                              height: 90,
                              color: Colors.grey.shade300,
                              child: const Icon(Icons.gamepad),
                            ),
                    ),
                    const SizedBox(width: 12),

                    // Game info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.gameName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              _buildStatusChip(item.status),
                              const Spacer(),
                              Text(
                                '$currentProgress%',
                                style: TextStyle(
                                  color: _getProgressColor(currentProgress),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Menu button
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert),
                      onSelected: (value) {
                        if (value == 'status') {
                          controller.showStatusDialog(item);
                        } else if (value == 'remove') {
                          _showRemoveDialog(item);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'status',
                          child: Row(
                            children: [
                              Icon(Icons.swap_horiz, size: 20),
                              SizedBox(width: 8),
                              Text('Change Status'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'remove',
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline,
                                  size: 20, color: Colors.red),
                              SizedBox(width: 8),
                              Text('Remove',
                                  style: TextStyle(color: Colors.red)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Progress slider (only for playing/backlog)
            if (item.status != GameStatus.completed)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: ProgressSlider(
                  initialProgress: currentProgress,
                  isSaving: isSaving,
                  onChanged: (value) {
                    controller.onProgressChanged(item.id, value);
                  },
                  onChangeEnd: (value) {
                    controller.saveProgress(item.id, value);
                  },
                ),
              ),
          ],
        ),
      );
    });
  }

  Widget _buildStatusChip(GameStatus status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _getStatusColor(status).withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.displayName,
        style: TextStyle(
          color: _getStatusColor(status),
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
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

  Color _getProgressColor(int progress) {
    if (progress < 25) return Colors.red.shade400;
    if (progress < 50) return Colors.orange.shade400;
    if (progress < 75) return Colors.blue.shade400;
    if (progress < 100) return Colors.green.shade400;
    return AppTheme.primaryColor;
  }

  void _showRemoveDialog(LibraryItem item) {
    Get.dialog(
      AlertDialog(
        title: const Text('Remove Game'),
        content: Text('Remove "${item.gameName}" from your library?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Get.back();
              controller.removeFromLibrary(item.id);
            },
            child: const Text('Remove', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
