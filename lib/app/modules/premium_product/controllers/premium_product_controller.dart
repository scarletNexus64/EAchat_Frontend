import 'package:get/get.dart';

// Note: PremiumProductController utilise maintenant l'ExplorerController
// qui a été migré vers les endpoints paginés. Le PremiumProductView
// utilise directement ExplorerController.premiumProducts qui sont
// maintenant chargés via getPremiumProductsPaginated()
class PremiumProductController extends GetxController {
  final count = 0.obs;
  
}
