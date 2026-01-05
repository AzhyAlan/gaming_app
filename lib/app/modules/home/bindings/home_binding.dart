import 'package:get/get.dart';

import '../../../data/providers/game_provider.dart';
import '../../../data/repositories/game_repository.dart';
import '../controllers/home_controller.dart';

/// Binding for Home screen.
class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<GameProvider>(() => GameProvider());

    Get.lazyPut<GameRepository>(
      () => GameRepository(provider: Get.find<GameProvider>()),
    );

    Get.lazyPut<HomeController>(
      () => HomeController(repository: Get.find<GameRepository>()),
      fenix: true,
    );
  }
}
