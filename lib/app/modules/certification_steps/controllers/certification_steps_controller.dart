import 'package:get/get.dart';
import 'package:eachat/app/data/models/ngoma_package.dart';
import 'package:eachat/app/routes/app_pages.dart';

class CertificationStepsController extends GetxController {
  // Package sélectionné
  late Package selectedPackage;

  // Étape actuelle (1, 2, 3)
  final RxInt currentStep = 1.obs;

  // État de completion de chaque étape
  final RxBool step1Completed = false.obs;
  final RxBool step2Completed = false.obs;
  final RxBool step3Completed = false.obs;

  // Données collectées
  final RxMap<String, dynamic> documentsData = <String, dynamic>{}.obs;
  final RxMap<String, dynamic> photoData = <String, dynamic>{}.obs;

  // Pour forcer le passage à l'étape suivante manuellement
  void forceNextStep() {
    print('🔄 Force moving to next step');
    if (currentStep.value == 1) {
      step1Completed.value = true;
      documentsData.value = {'completed': true};
    } else if (currentStep.value == 2) {
      step2Completed.value = true;
      photoData.value = {'completed': true};
    }
    nextStep();
  }

  @override
  void onInit() {
    super.onInit();
    print('🏁 CertificationStepsController onInit');
    // Récupérer le package depuis les arguments
    selectedPackage = Get.arguments as Package;
    print('📦 Package loaded: ${selectedPackage.name}');
  }

  @override
  void onReady() {
    super.onReady();
    print('🚀 CertificationStepsController onReady');
    // Vérifier si on doit naviguer automatiquement vers l'étape suivante
    _checkAutoNavigation();
  }

  // Vérification automatique de navigation
  void _checkAutoNavigation() {
    print(
        '🔍 CheckAutoNavigation: step1=${step1Completed.value}, step2=${step2Completed.value}, current=${currentStep.value}');
    // Si step 1 est complété et on est encore sur step 1, aller au step 2
    if (step1Completed.value && currentStep.value == 1) {
      print('🔄 Auto-navigating from step 1 to 2');
      nextStep();
    }
    // Si step 2 est complété et on est encore sur step 2, aller au step 3
    else if (step2Completed.value && currentStep.value == 2) {
      print('🔄 Auto-navigating from step 2 to 3');
      nextStep();
    } else {
      print('❌ No auto-navigation needed');
    }
  }

  // Navigation vers l'étape suivante
  void nextStep() {
    print('🔄 NextStep called: current=${currentStep.value}');
    if (currentStep.value < 3) {
      currentStep.value++;
      print('✅ Moved to step ${currentStep.value}');
    } else {
      print('❌ Cannot move beyond step 3');
    }
  }

  // Navigation vers l'étape précédente
  void previousStep() {
    print('🔙 PreviousStep called: current=${currentStep.value}');
    if (currentStep.value > 1) {
      currentStep.value--;
      print('✅ Moved to step ${currentStep.value}');
    } else {
      print('❌ Cannot move before step 1');
    }
  }

  // Aller à une étape spécifique
  void goToStep(int step) {
    print('🎯 GoToStep called: target=$step, current=${currentStep.value}');
    if (step >= 1 && step <= 3) {
      currentStep.value = step;
      print('✅ Moved to step ${currentStep.value}');
    } else {
      print('❌ Invalid step: $step');
    }
  }

  // Démarrer l'étape 1 (sélection documents)
  Future<void> startStep1() async {
    print('🚀 Starting Step 1...');
    final result = await Get.toNamed(Routes.DOCUMENT_TYPE_SELECTION);
    print('📝 Step 1 result: $result');
    if (result == true) {
      print('✅ Step 1 completed, moving to step 2');
      step1Completed.value = true;
      documentsData.value = {'completed': true};
      nextStep();
    } else {
      print('❌ Step 1 not completed, result: $result');
    }
  }

  // Démarrer l'étape 2 (photo selfie)
  Future<void> startStep2() async {
    final result = await Get.toNamed(Routes.CERTIFICATION_PHOTO);
    if (result == true) {
      step2Completed.value = true;
      photoData.value = {'completed': true};
      nextStep();
    }
  }

  // Démarrer l'étape 3 (paiement)
  Future<void> startStep3() async {
    final result =
        await Get.toNamed(Routes.SOUSCRIBTION, arguments: selectedPackage);
    if (result == true) {
      step3Completed.value = true;
      // Processus terminé
      Get.back(result: true);
    }
  }

  // Vérifier si on peut accéder à une étape
  bool canAccessStep(int step) {
    switch (step) {
      case 1:
        return true;
      case 2:
        return step1Completed.value;
      case 3:
        return step1Completed.value && step2Completed.value;
      default:
        return false;
    }
  }

  // Obtenir le titre de l'étape
  String getStepTitle(int step) {
    switch (step) {
      case 1:
        return 'Vérification d\'identité';
      case 2:
        return 'Photo de profil';
      case 3:
        return 'Paiement';
      default:
        return '';
    }
  }

  // Obtenir la description de l'étape
  String getStepDescription(int step) {
    switch (step) {
      case 1:
        return 'Importez vos documents d\'identité';
      case 2:
        return 'Prenez une photo de vous';
      case 3:
        return 'Finalisez votre souscription';
      default:
        return '';
    }
  }
}
