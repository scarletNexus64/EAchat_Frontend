import 'package:get/get.dart';
import 'package:eachat/app/data/provider/paymentProvider.dart';
import 'package:eachat/app/data/services/payment_service.dart';
import 'package:eachat/app/data/services/pdf_service.dart';
import 'package:eachat/app/modules/historytransactionsettings/controllers/historytransactionsettings_controller.dart';

class HistorytransactionsettingsBinding extends Bindings {
  @override
  void dependencies() {
    // S'assurer que le PaymentProvider est disponible
    if (!Get.isRegistered<PaymentProvider>()) {
      Get.put(PaymentProvider());
    }

    // S'assurer que le PaymentService est disponible
    if (!Get.isRegistered<PaymentService>()) {
      Get.put(PaymentService());
    }

    // Enregistrer le service PDF
    if (!Get.isRegistered<PdfService>()) {
      Get.put(PdfService());
    }

    // Enregistrement du contrôleur de paiement
    Get.lazyPut<HistorytransactionsettingsController>(
        () => HistorytransactionsettingsController());
  }
}
