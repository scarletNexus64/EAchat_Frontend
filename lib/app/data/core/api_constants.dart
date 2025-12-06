class ApiConstants {
  ApiConstants._();

  // Development URL
  static const String baseUrl = 'http://10.240.127.52:8001/api';
  static const String mediaBaseUrl = 'http://10.240.127.52:8001';

  // static const String baseUrl = 'https://eachat-api.com/api';
  // static const String mediaBaseUrl = 'https://eachat-api.com';

  static const String register = '$baseUrl/auth/register/';
  static const String login = '$baseUrl/auth/login/';
  static const String logout = '$baseUrl/auth/logout/';
  static const String generateOtp = '$baseUrl/auth/generate-otp/';
  static const String verifyOtp = '$baseUrl/auth/verify-otp/';

  static const String userProfile = '$baseUrl/users/profile/';

  static const String messages = '$baseUrl/messages/';
  static const String messageStatus = '$baseUrl/messages/status/';
  static const String categoriesHierarchy = '$baseUrl/categories-hierarchy/';

  static String categoriesHierarchyWithLang(String lang) =>
      '$baseUrl/categories-hierarchy/?lang=$lang';

  static const String allCategories = '$baseUrl/categories-restructured/';

  static String categoriesWithLang(String lang) =>
      '$baseUrl/categories/?lang=$lang';

  static const String oldSubcategories = '$baseUrl/subcategories/';

  static const String productsByMainCategory =
      '$baseUrl/products/main-category/';
  static const String productsBySubCategory = '$baseUrl/products/subcategory/';

  static const String allProducts = '$baseUrl/products/all/';
  static const String singleProducts = '$baseUrl/products/';
  static const String similarProducts = '$baseUrl/products/category/';

  static const String comments = '$baseUrl/comments/user/';
  static const String createComment = '$baseUrl/comments/';
  static const String premiumProducts = '$baseUrl/products/premium/';

  static const String friendRequests = '$baseUrl/friend-requests/';
  static const String friendRequestAction = '$baseUrl/friend-requests/';
  static const String friendRequestStatus = '$baseUrl/friend-requests/status/';

  static const String updateFcmToken = '$baseUrl/user/update-fcm-token/';
  static const String removeFcmToken = '$baseUrl/user/remove-fcm-token/';
  static const String getFcmTokens = '$baseUrl/user/fcm-tokens/';

  static const String messageUnreadCount = '$baseUrl/messages/';

  static const String getOrCreateConversation =
      '$baseUrl/conversations/get-or-create/';
  static const String conversationState = '$baseUrl/conversations/state/';
  static String conversationSync(int conversationId) =>
      '$baseUrl/conversations/$conversationId/sync/';

  static const String conversationUnreadCount =
      '$baseUrl/conversations/unread-count/';
  static String conversationMarkRead(int conversationId) =>
      '$baseUrl/conversations/$conversationId/mark-read/';
  static String conversationDelete(int conversationId) =>
      '$baseUrl/conversations/$conversationId/delete/';

  static const String mediaDownloadStatus = '$baseUrl/media/download-status/';
  static String mediaStatus(int messageId) =>
      '$baseUrl/media/status/$messageId/';
  static const String mediaCleanup = '$baseUrl/media/cleanup/';

  static const String packages = '$baseUrl/packages/';

  static const String profilePayment = '$baseUrl/profile/payment/';

  static const String allProfilePayments = '$baseUrl/profiles/with-phone/';

  static const String paymentComplete = '$baseUrl/payments/complete/';
  static const String paymentStatus = '$baseUrl/payments/status/';
  static const String premiumPaymentComplete =
      '$baseUrl/premium-payments/complete/';

  // Apple IAP endpoints
  static const String appleIAPPaymentComplete =
      '$baseUrl/apple-iap/payments/complete/';
  static const String appleIAPPremiumComplete =
      '$baseUrl/apple-iap/premium/complete/';
  static String appleIAPSubscriptionRenew(int subscriptionId) =>
      '$baseUrl/apple-iap/subscriptions/$subscriptionId/renew/';
  static String appleIAPTransactionStatus(String transactionId) =>
      '$baseUrl/apple-iap/transactions/$transactionId/status/';
  static const String cniUpload = '$baseUrl/user/cni/upload/';

  static const String notifications = '$baseUrl/notifications/';
  static const String notificationsRead = '$baseUrl/notifications/read/';
  static const String notificationsUnread = '$baseUrl/notifications/unread/';
  static const String notificationsDeleteAll =
      '$baseUrl/notifications/delete-all/';
  static String notificationDetail(int id) => '$baseUrl/notifications/$id/';
  static String notificationUpdate(int id) =>
      '$baseUrl/notifications/$id/update/';

  static const String userMe = '$baseUrl/user/me/';
  static const String updatePassword = '$baseUrl/profile/update-password/';
  static const String deleteAccount = '$baseUrl/auth/delete-account/';

  static const String verifyEmail = '$baseUrl/user/verify-email/';
  static const String verifyMobile = '$baseUrl/user/verify-mobile/';

  static const String profileUpdate = '$baseUrl/profile/update/';
  static const String verifyContact = '$baseUrl/profile/verify-contact/';
  static const String resendVerification =
      '$baseUrl/profile/resend-verification/';
  static const String checkPhoneNumber = '$baseUrl/profile/check-phone/';

  static const String userPreferences = '$baseUrl/user/preferences/';

  static const String locationsUser = '$baseUrl/locations/user/';
  static const String addLocation = '$baseUrl/locations/add/';
  static String updateLocation(int id) => '$baseUrl/locations/$id/';
  static String deleteLocation(int id) => '$baseUrl/locations/$id/';

  static const String maintenanceStatus = '$baseUrl/maintenance/status/';
  static const String maintenanceStatusAdmin =
      '$baseUrl/maintenance/status/admin/';

  static const String imageSimilarSearch = '$baseUrl/image-search/';

  // --- Home - 6 produits seulement ---
  static const String recent6Products = '$baseUrl/products/recent-6/';
  static const String favorite6Products = '$baseUrl/products/favorites-6/';
  static const String premium6Products = '$baseUrl/products/premium-6/';
  static const String nearby6Products = '$baseUrl/products/nearby-6/';

  // --- Versions paginées pour bottomsheet ---
  static const String recentProductsPaginated =
      '$baseUrl/products/recent-paginated/';
  static const String favoriteProductsPaginated =
      '$baseUrl/products/favorites-paginated/';
  static const String premiumProductsPaginated =
      '$baseUrl/products/premium-paginated/';
  static const String nearbyProductsPaginated =
      '$baseUrl/products/nearby-paginated/';

  // --- Par catégorie (6 produits) pour les filtres home ---
  static const String recent6ByCategory =
      '$baseUrl/products/category/{id}/recent-6/';
  static const String favorite6ByCategory =
      '$baseUrl/products/category/{id}/favorites-6/';
  static const String premium6ByCategory =
      '$baseUrl/products/category/{id}/premium-6/';
  static const String nearby6ByCategory =
      '$baseUrl/products/category/{id}/nearby-6/';

  // --- Produits paginés pour explorer ---
  static const String allProductsPaginated = '$baseUrl/products/all-paginated/';
  static const String productsByCategoryPaginated =
      '$baseUrl/products/category/{id}/paginated/';

  static const String checkUsername = '$baseUrl/profile/check-username/';

  static const String rejectedDocuments = '$baseUrl/users/rejected-documents/';

  // Product Audience APIs
  static String productAudienceByUser(int userId) =>
      '$baseUrl/product-audience/user/$userId/';
  static const String createAudience = '$baseUrl/product-audience/create/';

  static const int connectTimeout = 30000;
  static const int receiveTimeout = 30000;

  static const Map<String, String> defaultHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };
}
