// lib/app/controllers/payment_controller.dart
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:eachat/app/data/models/ngoma_payment_model.dart';
import 'package:eachat/app/data/services/payment_service.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';

class HistorytransactionsettingsController extends GetxController {
  final PaymentService _paymentService = Get.find<PaymentService>();
  final TempStorageService _tempStorage = Get.find<TempStorageService>();

  // Liste des paiements
  final payments = <PaymentModel>[].obs;

  // Pagination
  final currentPage = 1.obs;
  final totalItems = 0.obs;
  final hasNextPage = false.obs;
  final hasPreviousPage = false.obs;
  final pageSize = 20.obs;

  // Filtres
  final selectedStatus = Rx<String?>(null);
  final dateFrom = Rx<DateTime?>(null);
  final dateTo = Rx<DateTime?>(null);

  // États
  final isLoading = false.obs;
  final errorMessage = Rx<String?>(null);

  // Pour filtrer les données
  final statusOptions = [
    {'value': null, 'label': 'Tous les statuts'},
    {'value': 'pending', 'label': 'En attente'},
    {'value': 'success', 'label': 'Réussi'},
    {'value': 'error', 'label': 'Échoué'},
    {'value': 'cancelled', 'label': 'Annulé'},
  ];

  // Variable pour déterminer si l'utilisateur est un admin
  final isAdmin = false.obs;

  @override
  void onInit() {
    super.onInit();
    // Forcer le filtre sur "Réussi" uniquement
    selectedStatus.value = 'success';
    // Vérifier si l'utilisateur est admin
    loadUserType();
  }

  // Chargement du type d'utilisateur
  Future<void> loadUserType() async {
    final user = _tempStorage.getCurrentUser();
    if (user != null) {
      // Vous devrez adapter cette logique selon la façon dont vous identifiez un admin
      // Par exemple, vérifier si l'utilisateur a un champ is_staff ou is_admin à true
      // Ici, c'est juste un exemple, remplacez par votre propre logique
      isAdmin.value = false;

      if (kDebugMode) {
        print('👤 User type loaded: ${isAdmin.value ? "Admin" : "User"}');
      }

      // Charger les paiements appropriés
      if (isAdmin.value) {
        loadAllPayments();
      } else {
        loadUserPayments();
      }
    } else {
      errorMessage.value = "Informations utilisateur non disponibles";
      if (kDebugMode) {
        print('❌ User information not available');
      }
    }
  }

  // Chargement de tous les paiements (admin seulement)
  Future<void> loadAllPayments() async {
    try {
      isLoading.value = true;
      errorMessage.value = null;

      // Formater les dates pour l'API
      final formattedDateFrom = dateFrom.value != null
          ? DateFormat('yyyy-MM-dd').format(dateFrom.value!)
          : null;

      final formattedDateTo = dateTo.value != null
          ? DateFormat('yyyy-MM-dd').format(dateTo.value!)
          : null;

      final response = await _paymentService.getAllPayments(
        page: currentPage.value,
        size: pageSize.value,
        status: selectedStatus.value,
        dateFrom: formattedDateFrom,
        dateTo: formattedDateTo,
      );

      if (kDebugMode) {
        print('📊 Payments loaded: ${response['count']} total');
      }

      final paymentResponse = PaymentResponse.fromJson(response);

      payments.clear();
      payments.addAll(paymentResponse.results);

      totalItems.value = paymentResponse.count;
      hasNextPage.value = paymentResponse.next != null;
      hasPreviousPage.value = paymentResponse.previous != null;
    } catch (e) {
      errorMessage.value = e.toString();
      if (kDebugMode) {
        print('❌ Error loading all payments: $e');
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Chargement des paiements de l'utilisateur connecté
  Future<void> loadUserPayments() async {
    try {
      isLoading.value = true;
      errorMessage.value = null;

      final userId = _tempStorage.getUserId();
      if (userId == null) {
        errorMessage.value = 'Informations utilisateur non disponibles';
        if (kDebugMode) {
          print('❌ User ID is null');
        }
        return;
      }

      final response = await _paymentService.getUserPayments(userId);

      if (kDebugMode) {
        print('📊 User payments loaded: ${response.length}');
      }

      payments.clear();
      final allPayments =
          response.map((payment) => PaymentModel.fromJson(payment)).toList();

      // Filtrer pour ne garder que les transactions "success" (Réussi)
      final successPayments =
          allPayments.where((payment) => payment.status == 'success').toList();
      payments.addAll(successPayments);

      if (kDebugMode) {
        print(
            '📊 Success payments filtered: ${successPayments.length} out of ${allPayments.length}');
      }

      // Pour les paiements utilisateur, on n'a pas de pagination
      totalItems.value = payments.length;
      hasNextPage.value = false;
      hasPreviousPage.value = false;
    } catch (e) {
      errorMessage.value = e.toString();
      if (kDebugMode) {
        print('❌ Error loading user payments: $e');
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Méthodes pour la pagination (admin seulement)
  void nextPage() {
    if (hasNextPage.value) {
      currentPage.value++;
      if (isAdmin.value) {
        loadAllPayments();
      }
    }
  }

  void previousPage() {
    if (hasPreviousPage.value) {
      currentPage.value--;
      if (isAdmin.value) {
        loadAllPayments();
      }
    }
  }

  void goToPage(int page) {
    if (page > 0) {
      currentPage.value = page;
      if (isAdmin.value) {
        loadAllPayments();
      }
    }
  }

  // Méthodes pour les filtres
  void updateStatusFilter(String? status) {
    // Forcer le statut à 'success' pour ne montrer que les transactions réussies
    selectedStatus.value = 'success';
    currentPage.value = 1; // Retour à la première page
    if (isAdmin.value) {
      loadAllPayments();
    } else {
      // Pour les utilisateurs non-admin, on pourrait implémenter un filtrage local
      // des paiements déjà chargés
      loadUserPayments();
    }
  }

  void updateDateFilter(DateTime? from, DateTime? to) {
    dateFrom.value = from;
    dateTo.value = to;
    currentPage.value = 1; // Retour à la première page
    if (isAdmin.value) {
      loadAllPayments();
    } else {
      // Pour les utilisateurs non-admin, on pourrait implémenter un filtrage local
      loadUserPayments();
    }
  }

  void resetFilters() {
    // Garder le filtre sur 'success' même lors du reset
    selectedStatus.value = 'success';
    dateFrom.value = null;
    dateTo.value = null;
    currentPage.value = 1;
    if (isAdmin.value) {
      loadAllPayments();
    } else {
      loadUserPayments();
    }
  }

  // Vérifier l'état d'un paiement spécifique
  Future<Map<String, dynamic>> checkPaymentStatus(String reference) async {
    try {
      final result = await _paymentService.checkPaymentStatus(reference);
      if (kDebugMode) {
        print('✅ Payment status checked: $result');
      }
      return result;
    } catch (e) {
      errorMessage.value = e.toString();
      if (kDebugMode) {
        print('❌ Error checking payment status: $e');
      }
      return {'error': e.toString()};
    }
  }

  // Actualiser les données
  void refreshData() {
    if (isAdmin.value) {
      loadAllPayments();
    } else {
      loadUserPayments();
    }
  }
}
