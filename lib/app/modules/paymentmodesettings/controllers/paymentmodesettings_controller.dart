import 'package:get/get.dart';
import 'package:flutter/foundation.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';

class PaymentmodesettingsController extends GetxController {
  late final AppLifecycleService _lifecycleService;
  final selectedPaymentMethod = ''.obs;
  final savedPaymentMethods = <PaymentMethod>[].obs;

  @override
  void onInit() {
    super.onInit();

    // Initialiser AppLifecycleService
    _lifecycleService = Get.find<AppLifecycleService>();

    loadSavedPaymentMethods();

    // Ajouter listeners pour la sauvegarde automatique
    ever(selectedPaymentMethod, (_) => _saveCurrentState());
    ever(savedPaymentMethods, (_) => _saveCurrentState());

    // Restaurer l'état si nécessaire
    _restoreStateIfNeeded();
  }

  void loadSavedPaymentMethods() {
    // TODO: Charger depuis l'API
    savedPaymentMethods.value = [
      PaymentMethod(
        id: '1',
        type: PaymentType.mobileMoneyOrange,
        number: '+237 6XX XXX XXX',
        isDefault: true,
      ),
      PaymentMethod(
        id: '2',
        type: PaymentType.mobileMoneyMtn,
        number: '+237 6XX XXX XXX',
        isDefault: false,
      ),
      PaymentMethod(
        id: '3',
        type: PaymentType.visa,
        number: '**** **** **** 4242',
        isDefault: false,
        expiryDate: '12/25',
      ),
    ];
  }

  void addPaymentMethod(PaymentType type) {
    Get.toNamed('/add-payment-method', arguments: type);
  }

  void removePaymentMethod(String id) {
    savedPaymentMethods.removeWhere((method) => method.id == id);
    _saveCurrentState();
    // TODO: Synchroniser avec l'API
    Get.snackbar(
      'Succès',
      'Moyen de paiement supprimé',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  void setDefaultPaymentMethod(String id) {
    final newMethods = savedPaymentMethods.map((method) {
      return PaymentMethod(
        id: method.id,
        type: method.type,
        number: method.number,
        isDefault: method.id == id,
        expiryDate: method.expiryDate,
      );
    }).toList();

    savedPaymentMethods.value = newMethods;
    _saveCurrentState();
    // TODO: Synchroniser avec l'API
    Get.snackbar(
      'Succès',
      'Moyen de paiement par défaut mis à jour',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  /// Restaure l'état si l'utilisateur revient d'un changement d'application récent
  void _restoreStateIfNeeded() {
    try {
      if (_lifecycleService.hasRecentlySwitchedApps) {
        // Restaurer la méthode de paiement sélectionnée
        final savedSelectedMethod =
            _lifecycleService.getState<String>('payment_selected_method');
        if (savedSelectedMethod != null && savedSelectedMethod.isNotEmpty) {
          selectedPaymentMethod.value = savedSelectedMethod;
        }

        // Restaurer les méthodes de paiement sauvegardées
        final savedMethodsData = _lifecycleService
            .getState<List<Map<String, dynamic>>>('payment_saved_methods');
        if (savedMethodsData != null && savedMethodsData.isNotEmpty) {
          savedPaymentMethods.value = savedMethodsData.map((data) {
            return PaymentMethod(
              id: data['id'] as String,
              type: PaymentType.values.firstWhere(
                (type) => type.toString().split('.').last == data['type'],
                orElse: () => PaymentType.visa,
              ),
              number: data['number'] as String,
              isDefault: data['isDefault'] as bool,
              expiryDate: data['expiryDate'] as String?,
            );
          }).toList();
        }

        if (kDebugMode) {
          print(
              '✅ État des moyens de paiement restauré depuis AppLifecycleService');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print(
            '❌ Erreur lors de la restauration de l\'état des moyens de paiement: $e');
      }
    }
  }

  /// Sauvegarde l'état actuel dans AppLifecycleService
  void _saveCurrentState() {
    try {
      // Sauvegarder la méthode sélectionnée
      _lifecycleService.saveState(
          'payment_selected_method', selectedPaymentMethod.value);

      // Sauvegarder les méthodes de paiement sous forme de Map
      final methodsData = savedPaymentMethods.map((method) {
        return {
          'id': method.id,
          'type': method.type.toString().split('.').last,
          'number': method.number,
          'isDefault': method.isDefault,
          'expiryDate': method.expiryDate,
        };
      }).toList();
      _lifecycleService.saveState('payment_saved_methods', methodsData);

      if (kDebugMode) {
        print(
            '💾 État des moyens de paiement sauvegardé dans AppLifecycleService');
      }
    } catch (e) {
      if (kDebugMode) {
        print(
            '❌ Erreur lors de la sauvegarde de l\'état des moyens de paiement: $e');
      }
    }
  }
}

enum PaymentType {
  mobileMoneyOrange,
  mobileMoneyMtn,
  visa,
  mastercard,
  paypal,
}

class PaymentMethod {
  final String id;
  final PaymentType type;
  final String number;
  final bool isDefault;
  final String? expiryDate;

  PaymentMethod({
    required this.id,
    required this.type,
    required this.number,
    required this.isDefault,
    this.expiryDate,
  });

  String get typeLabel {
    switch (type) {
      case PaymentType.mobileMoneyOrange:
        return 'Orange Money';
      case PaymentType.mobileMoneyMtn:
        return 'MTN Mobile Money';
      case PaymentType.visa:
        return 'Visa Card';
      case PaymentType.mastercard:
        return 'Mastercard';
      case PaymentType.paypal:
        return 'PayPal';
    }
  }

  String get iconPath {
    switch (type) {
      case PaymentType.mobileMoneyOrange:
        return 'assets/icons/orange.png';
      case PaymentType.mobileMoneyMtn:
        return 'assets/icons/mtn.png';
      case PaymentType.visa:
        return 'assets/icons/visa.png';
      case PaymentType.mastercard:
        return 'assets/icons/mastercard.png';
      case PaymentType.paypal:
        return 'assets/icons/paypal.png';
    }
  }
}
