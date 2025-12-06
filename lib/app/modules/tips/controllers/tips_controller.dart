import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/data/services/localization_service.dart';

class TipsController extends GetxController
    with GetSingleTickerProviderStateMixin {
  late PageController pageController;
  late AnimationController slideHintController;
  final RxInt pageIndex = 0.obs;
  final RxDouble slideHintAnimation = 0.0.obs;
  final _tempStorage = Get.find<TempStorageService>();
  final _localizationService = Get.find<LocalizationService>();

  List<Onbord> get onbordData => [
        Onbord(
          image: "assets/Illustration/Illustration-0.png",
          imageDarkTheme: "assets/Illustration/Illustration_darkTheme_0.png",
          title: _localizationService.tr('tips_onboard_1_title'),
          description: _localizationService.tr('tips_onboard_1_description'),
        ),
        Onbord(
          image: "assets/Illustration/Illustration-1.png",
          imageDarkTheme: "assets/Illustration/Illustration_darkTheme_1.png",
          title: _localizationService.tr('tips_onboard_2_title'),
          description: _localizationService.tr('tips_onboard_2_description'),
        ),
        Onbord(
          image: "assets/Illustration/Illustration-3.png",
          imageDarkTheme: "assets/Illustration/Illustration_darkTheme_3.png",
          title: _localizationService.tr('tips_onboard_3_title'),
          description: _localizationService.tr('tips_onboard_3_description'),
        ),
        Onbord(
          image: "assets/Illustration/Illustration-4.png",
          imageDarkTheme: "assets/Illustration/Illustration_darkTheme_4.png",
          title: _localizationService.tr('tips_onboard_4_title'),
          description: _localizationService.tr('tips_onboard_4_description'),
        ),
      ];

  bool get isLastPage => pageIndex.value == onbordData.length - 1;

  @override
  void onInit() {
    super.onInit();
    pageController = PageController(initialPage: 0);
    slideHintController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    slideHintController.addListener(() {
      slideHintAnimation.value = slideHintController.value;
    });

    pageController.addListener(() {
      pageIndex.value = pageController.page!.round();
    });

    _showSlideHint();
  }

  Future<void> _showSlideHint() async {
    await Future.delayed(const Duration(seconds: 1));
    slideHintController.repeat(reverse: true);
    await Future.delayed(const Duration(seconds: 6));
    slideHintController.stop();
  }

  void setPageIndex(int value) {
    pageIndex.value = value;
  }

  void onStartAdventure() {
    _tempStorage.setHasSeenTips(true);
    Get.offNamed(Routes.TAG);
  }

  @override
  void onClose() {
    pageController.dispose();
    slideHintController.dispose();
    super.onClose();
  }
}

@immutable
class Onbord {
  final String image, title, description;
  final String? imageDarkTheme;

  const Onbord({
    required this.image,
    required this.title,
    this.description = "",
    this.imageDarkTheme,
  });
}
