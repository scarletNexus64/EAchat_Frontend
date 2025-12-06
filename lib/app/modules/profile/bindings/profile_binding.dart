import 'package:get/get.dart';
import 'package:eachat/app/data/provider/comment_provider.dart';
import 'package:eachat/app/data/services/comment_service.dart';

import '../controllers/profile_controller.dart';

class ProfileBinding extends Bindings {
  @override
  void dependencies() {
    // Ne ré-injectons pas ces services s'ils existent déjà
    if (!Get.isRegistered<CommentService>()) {
      Get.put(CommentService(), permanent: true);
    }

    // Utilisons les services existants, ou créons-les s'ils n'existent pas encore
    final commentService = Get.find<CommentService>();

    // Obtenons ou créons le provider
    if (!Get.isRegistered<CommentProvider>()) {
      Get.put(CommentProvider(commentService: commentService), permanent: true);
    }

    // Le controller de profil
    Get.lazyPut<ProfileController>(
      () => ProfileController(),
    );
  }
}
