import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../core/utils/storage_service.dart';
import '../../../routes/app_routes.dart';

/// Controller for splash screen.
/// Handles initialization and routing based on auth state.
class SplashController extends GetxController {
  @override
  void onInit() {
    super.onInit();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      // Simulate loading time for splash animation
      await Future.delayed(const Duration(seconds: 2));

      // Check auth state and navigate
      bool isAuthenticated = false;

      try {
        final storage = Get.find<StorageService>();
        isAuthenticated = storage.isAuthenticated;
      } catch (e) {
        debugPrint('StorageService not found: $e');
        isAuthenticated = false;
      }

      if (isAuthenticated) {
        Get.offAllNamed(AppRoutes.home);
      } else {
        Get.offAllNamed(AppRoutes.login);
      }
    } catch (e) {
      debugPrint('Splash initialization error: $e');
      // Navigate to login on any error
      Get.offAllNamed(AppRoutes.login);
    }
  }
}
