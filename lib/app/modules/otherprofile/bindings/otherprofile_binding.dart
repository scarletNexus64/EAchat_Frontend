import 'package:get/get.dart';
import 'package:eachat/app/data/provider/comment_provider.dart';
import 'package:eachat/app/data/services/comment_service.dart';
import 'package:eachat/app/data/services/profile_service.dart';
import '../controllers/otherprofile_controller.dart';

class OtherprofileBinding extends Bindings {
  @override
  void dependencies() {
    // Récupérer l'ID et s'assurer qu'il est converti en int
    final userId = int.parse(Get.arguments.toString());

    // S'assurer que les services nécessaires sont disponibles
    if (!Get.isRegistered<ProfileService>()) {
      Get.put(ProfileService());
    }

    // Assurer que le CommentService est disponible
    if (!Get.isRegistered<CommentService>()) {
      Get.put(CommentService(), permanent: true);
    }

    // Assurer que le CommentProvider est disponible
    if (!Get.isRegistered<CommentProvider>()) {
      final commentService = Get.find<CommentService>();
      Get.put(CommentProvider(commentService: commentService), permanent: true);
    }

    // Initialiser le controller avec l'ID de l'utilisateur
    Get.lazyPut<OtherProfileController>(
      () => OtherProfileController(userId),
    );
  }
}
