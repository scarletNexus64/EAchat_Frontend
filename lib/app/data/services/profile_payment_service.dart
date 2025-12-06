// profile_payment_service.dart
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:eachat/app/data/models/ngoma_profilepayment.dart';
import 'package:eachat/app/data/models/ngoma_subscription.dart';
import 'package:eachat/app/data/provider/profile_payment_provider.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';

class ProfilePaymentService extends GetxService {
  late final ProfilePaymentProvider _provider;
  late final TempStorageService _tempStorage;

  final profile = Rx<ProfilePayment?>(null);
  final subscriptions = RxList<Subscription>([]);
  final selectedSubscriptionIndex = 0.obs;
  final isLoading = false.obs;
  final hasError = false.obs;
  final errorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    _provider = Get.find<ProfilePaymentProvider>();
    _tempStorage = Get.find<TempStorageService>();
  }

  Subscription? get selectedSubscription => subscriptions.isNotEmpty &&
          selectedSubscriptionIndex.value < subscriptions.length
      ? subscriptions[selectedSubscriptionIndex.value]
      : null;

  bool get hasActiveSubscription =>
      subscriptions.any((sub) => !sub.isFreeTrial && sub.isActive);

  Subscription? get freeTrialSubscription =>
      subscriptions.firstWhereOrNull((sub) => sub.isFreeTrial);

  List<Subscription> get activeSubscriptions =>
      subscriptions.where((sub) => sub.isActive).toList();

  Future<ProfilePaymentResponse?> getProfilePayment() async {
    isLoading.value = true;
    hasError.value = false;
    errorMessage.value = '';

    try {
      final userId = _tempStorage.getUserId();

      if (userId == null) {
        if (kDebugMode) {
          print('❌ User ID is null');
        }
        hasError.value = true;
        errorMessage.value = 'Session utilisateur non trouvée';
        return null;
      }

      if (kDebugMode) {
        print('🔍 Getting profile payment for user ID: $userId');
      }

      final response = await _provider.getProfilePayment(userId);

      if (response.statusCode == 200 && response.body != null) {
        if (kDebugMode) {
          print('✅ Successfully fetched profile payment data');
        }

        final profilePaymentResponse =
            ProfilePaymentResponse.fromJson(response.body);

        profile.value = profilePaymentResponse.profile;
        subscriptions.value = profilePaymentResponse.subscriptions;

        _setInitialSelectedSubscription();

        return profilePaymentResponse;
      } else {
        if (kDebugMode) {
          print(
              '❌ Failed to fetch profile payment: ${response.statusCode} - ${response.body}');
        }
        hasError.value = true;
        errorMessage.value = 'Erreur lors du chargement des données';
        return null;
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error in ProfilePaymentService.getProfilePayment: $e');
        print('📍 Stack trace: $stackTrace');
      }
      hasError.value = true;
      errorMessage.value = 'Une erreur est survenue: $e';
      return null;
    } finally {
      isLoading.value = false;
    }
  }

  Future<List<ProfilePaymentResponse>> getAllProfilePayments() async {
    try {
      if (kDebugMode) {
        print('🔍 Getting all profile payments');
      }

      final response = await _provider.getAllProfilePayments();

      if (response.statusCode == 200 && response.body != null) {
        if (kDebugMode) {
          print('✅ Successfully fetched all profile payment data');
          print('📊 Response type: ${response.body.runtimeType}');
        }

        List<dynamic> profilePaymentsData;

        if (response.body is Map && response.body.containsKey('profiles')) {
          profilePaymentsData = response.body['profiles'];
          if (kDebugMode) {
            print(
                '📊 Found ${response.body['count']} profiles with phone numbers');
          }
        } else if (response.body is List) {
          profilePaymentsData = response.body;
        } else {
          if (kDebugMode) {
            print('❌ Unexpected response format: ${response.body}');
          }
          return [];
        }

        final profilePayments = profilePaymentsData
            .map((data) => ProfilePaymentResponse.fromJson(data))
            .toList();

        if (kDebugMode) {
          print('📊 Parsed ${profilePayments.length} profile payments');
        }

        return profilePayments;
      } else {
        if (kDebugMode) {
          print(
              '❌ Failed to fetch all profile payments: ${response.statusCode} - ${response.body}');
        }
        return [];
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error in ProfilePaymentService.getAllProfilePayments: $e');
        print('📍 Stack trace: $stackTrace');
      }
      return [];
    }
  }

  void _setInitialSelectedSubscription() {
    if (subscriptions.isEmpty) return;

    final activeNonFreeIndex =
        subscriptions.indexWhere((sub) => !sub.isFreeTrial && sub.isActive);

    if (activeNonFreeIndex >= 0) {
      selectedSubscriptionIndex.value = activeNonFreeIndex;
      return;
    }

    final freeTrialIndex = subscriptions.indexWhere((sub) => sub.isFreeTrial);

    if (freeTrialIndex >= 0) {
      selectedSubscriptionIndex.value = freeTrialIndex;
      return;
    }

    selectedSubscriptionIndex.value = 0;
  }

  void selectSubscription(int index) {
    if (index >= 0 && index < subscriptions.length) {
      selectedSubscriptionIndex.value = index;
    }
  }

  Future<void> refreshData() async {
    await getProfilePayment();
  }

  Future<bool> renameSubscription(int subscriptionId, String newLabel) async {
    try {
      if (kDebugMode) {
        print('🔍 Renaming subscription $subscriptionId to: $newLabel');
      }

      final response =
          await _provider.renameSubscription(subscriptionId, newLabel);

      if (response.statusCode == 200) {
        if (kDebugMode) {
          print('✅ Successfully renamed subscription');
        }

        // Update the local subscription label
        final subIndex =
            subscriptions.indexWhere((sub) => sub.id == subscriptionId);
        if (subIndex != -1) {
          final updatedSub = subscriptions[subIndex];
          subscriptions[subIndex] = Subscription(
            id: updatedSub.id,
            label: newLabel,
            isFreeTrial: updatedSub.isFreeTrial,
            isFreezed: updatedSub.isFreezed,
            isExpired: updatedSub.isExpired,
            expiredDate: updatedSub.expiredDate,
            storageUsed: updatedSub.storageUsed,
            storageAvailable: updatedSub.storageAvailable,
            productsCount: updatedSub.productsCount,
            createdAt: updatedSub.createdAt,
            updatedAt: updatedSub.updatedAt,
            package: updatedSub.package,
          );
        }

        return true;
      } else {
        if (kDebugMode) {
          print(
              '❌ Failed to rename subscription: ${response.statusCode} - ${response.body}');
        }
        return false;
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error in ProfilePaymentService.renameSubscription: $e');
        print('📍 Stack trace: $stackTrace');
      }
      return false;
    }
  }
}
