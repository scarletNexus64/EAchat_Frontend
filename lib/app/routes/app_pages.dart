import 'package:get/get.dart';
import 'package:eachat/app/modules/importcni/views/document_type_selection_view.dart';
import 'package:eachat/app/modules/certification_steps/bindings/certification_steps_binding.dart';
import 'package:eachat/app/modules/certification_steps/views/certification_steps_view.dart';
import 'package:eachat/app/modules/certification_steps/views/certification_photo_view.dart';

import '../modules/cachesettings/bindings/cachesettings_binding.dart';
import '../modules/cachesettings/views/cachesettings_view.dart';
import '../modules/categories/bindings/categories_binding.dart';
import '../modules/categories/views/categories_view.dart';
import '../modules/changepassword/bindings/changepassword_binding.dart';
import '../modules/changepassword/views/changepassword_view.dart';
import '../modules/contactus/bindings/contactus_binding.dart';
import '../modules/contactus/views/contactus_view.dart';
import '../modules/explorer/bindings/explorer_binding.dart';
import '../modules/explorer/views/explorer_view.dart';
import '../modules/faq/bindings/faq_binding.dart';
import '../modules/faq/views/faq_view.dart';
import '../modules/favorite/bindings/favorite_binding.dart';
import '../modules/favorite/views/favorite_view.dart';
import '../modules/helpsupport/bindings/helpsupport_binding.dart';
import '../modules/helpsupport/views/helpsupport_view.dart';
import '../modules/historypost/bindings/historypost_binding.dart';
import '../modules/historypost/views/historypost_view.dart';
import '../modules/historytransactionsettings/bindings/historytransactionsettings_binding.dart';
import '../modules/historytransactionsettings/views/historytransactionsettings_view.dart';
import '../modules/image_search/bindings/image_search_binding.dart';
import '../modules/image_search/views/image_search_view.dart';
import '../modules/importcni/bindings/importcni_binding.dart';
import '../modules/importcni/views/importcni_view.dart';
import '../modules/index/bindings/home_binding.dart';
import '../modules/index/bindings/splash_binding.dart';
import '../modules/index/bindings/welcome_binding.dart';
import '../modules/index/views/home_view.dart';
import '../modules/index/views/splash_view.dart';
import '../modules/index/views/welcome_view.dart';
import '../modules/lite_map/bindings/lite_map_binding.dart';
import '../modules/lite_map/views/lite_map_view.dart';
import '../modules/localisationsettings/bindings/localisationsettings_binding.dart';
import '../modules/localisationsettings/views/localisationsettings_view.dart';
import '../modules/login/bindings/login_binding.dart';
import '../modules/login/views/login_view.dart';
import '../modules/main/bindings/main_binding.dart';
import '../modules/main/views/main_view.dart';
import '../modules/maintenance/bindings/maintenance_binding.dart';
import '../modules/maintenance/views/maintenance_view.dart';
import '../modules/map/bindings/map_binding.dart';
import '../modules/map/views/map_view.dart';
import '../modules/offline/bindings/offline_binding.dart';
import '../modules/offline/views/offline_view.dart';
import '../modules/notification/bindings/notification_binding.dart';
import '../modules/notification/views/notification_view.dart';
import '../modules/otherprofile/bindings/otherprofile_binding.dart';
import '../modules/otherprofile/views/otherprofile_view.dart';
import '../modules/otp/bindings/otp_binding.dart';
import '../modules/otp/views/otp_view.dart';
import '../modules/package/bindings/package_binding.dart';
import '../modules/package/views/package_view.dart';
import '../modules/password_reset/bindings/password_reset_binding.dart';
import '../modules/password_reset/views/password_reset_view.dart';
import '../modules/paymentmodesettings/bindings/paymentmodesettings_binding.dart';
import '../modules/paymentmodesettings/views/paymentmodesettings_view.dart';
import '../modules/post/bindings/post_binding.dart';
import '../modules/post/views/post_view.dart';
import '../modules/premium_product/bindings/premium_product_binding.dart';
import '../modules/premium_product/views/premium_product_view.dart';
import '../modules/pricelist/bindings/pricelist_binding.dart';
import '../modules/pricelist/views/pricelist_view.dart';
import '../modules/privacy/bindings/privacy_binding.dart';
import '../modules/privacy/views/privacy_view.dart';
import '../modules/productdetail/bindings/productdetail_binding.dart';
import '../modules/productdetail/views/productdetail_view.dart';
import '../modules/profile/bindings/profile_binding.dart';
import '../modules/profile/views/profile_view.dart';
import '../modules/profilesetting/bindings/profilesetting_binding.dart';
import '../modules/profilesetting/views/profilesetting_view.dart';
import '../modules/profilvendor/bindings/profilvendor_binding.dart';
import '../modules/profilvendor/views/profilvendor_view.dart';
import '../modules/register/bindings/register_binding.dart';
import '../modules/register/views/register_view.dart';
import '../modules/registerdone/bindings/registerdone_binding.dart';
import '../modules/registerdone/views/registerdone_view.dart';
import '../modules/registerstep1/bindings/registerstep1_binding.dart';
import '../modules/registerstep1/views/registerstep1_view.dart';
import '../modules/registerstep2/bindings/mapdecision_binding.dart';
import '../modules/registerstep2/bindings/registerstep2_binding.dart';
import '../modules/registerstep2/views/mapdecision_view.dart';
import '../modules/registerstep2/views/registerstep2_view.dart';
import '../modules/reset_otp/bindings/reset_otp_binding.dart';
import '../modules/reset_otp/views/reset_otp_view.dart';
import '../modules/reset_password/bindings/reset_password_binding.dart';
import '../modules/reset_password/views/reset_password_view.dart';
import '../modules/settings/bindings/settings_binding.dart';
import '../modules/settings/views/settings_view.dart';
import '../modules/souscribtion/bindings/souscribtion_binding.dart';
import '../modules/souscribtion/views/souscribtion_view.dart';
import '../modules/tag/bindings/tag_binding.dart';
import '../modules/tag/views/tag_view.dart';
import '../modules/terms/bindings/terms_binding.dart';
import '../modules/terms/views/terms_view.dart';
import '../modules/tips/bindings/tips_binding.dart';
import '../modules/tips/views/tips_view.dart';
import '../modules/wishlist/bindings/wishlist_binding.dart';
import '../modules/wishlist/views/wishlist_view.dart';
import '../modules/editproduct/bindings/edit_product_binding.dart';
import '../modules/editproduct/views/edit_product_view.dart';
import '../modules/apple_phone_verification/bindings/apple_phone_verification_binding.dart';
import '../modules/apple_phone_verification/views/apple_phone_verification_view.dart';
import '../modules/apple_registration/bindings/apple_registration_binding.dart';
import '../modules/apple_registration/views/apple_registration_view.dart';

// import '../modules/devicesconnected/bindings/devicesconnected_binding.dart';
// import '../modules/devicesconnected/views/devicesconnected_view.dart';

part 'app_routes.dart';

class AppPages {
  AppPages._();

  static const INITIAL = Routes.HOME;
  static const SPLASH = Routes.SPLASH;
  static const WELCOME = Routes.WELCOME;
  static const LOGIN = Routes.LOGIN;
  static const HOME = Routes.HOME;
  static const MAIN = Routes.MAIN;

  static final routes = [
    GetPage(
      name: _Paths.HOME,
      page: () => HomeView(),
      binding: HomeBinding(),
    ),
    GetPage(
      name: _Paths.SPLASH,
      page: () => const SplashView(),
      binding: SplashBinding(),
    ),
    GetPage(
      name: _Paths.WELCOME,
      page: () => const WelcomeView(),
      binding: WelcomeBinding(),
    ),
    GetPage(
      name: _Paths.LOGIN,
      page: () => const LoginView(),
      binding: LoginBinding(),
    ),
    GetPage(
      name: _Paths.TIPS,
      page: () => const TipsView(),
      binding: TipsBinding(),
    ),
    GetPage(
      name: _Paths.TAG,
      page: () => const TagView(),
      binding: TagBinding(),
    ),
    GetPage(
      name: _Paths.REGISTER,
      page: () => const RegisterView(),
      binding: RegisterBinding(),
    ),
    GetPage(
      name: _Paths.TERMS,
      page: () => const TermsView(),
      binding: TermsBinding(),
    ),
    GetPage(
      name: _Paths.PRIVACY,
      page: () => const PrivacyView(),
      binding: PrivacyBinding(),
    ),
    GetPage(
      name: _Paths.EXPLORER,
      page: () => const ExplorerView(),
      binding: ExplorerBinding(),
    ),
    GetPage(
      name: Routes.MAP,
      page: () => const MapView(),
      binding: MapBinding(),
    ),
    GetPage(
      name: _Paths.FAVORITE,
      page: () => const FavoriteView(),
      binding: FavoriteBinding(),
    ),
    GetPage(
      name: '${Routes.PROFILE}/:id',
      page: () {
        final id = int.tryParse(Get.parameters['id'] ?? '') ?? 0;
        return ProfileView(profileId: id);
      },
      binding: ProfileBinding(),
    ),
    GetPage(
      name: _Paths.SETTINGS,
      page: () => const SettingsView(),
      binding: SettingsBinding(),
    ),
    GetPage(
      name: _Paths.MAIN,
      page: () => const MainView(),
      binding: MainBinding(),
    ),
    GetPage(
      name: _Paths.POST,
      page: () => const PostView(),
      binding: PostBinding(),
    ),
    GetPage(
      name: _Paths.PROFILVENDOR,
      page: () => const ProfilvendorView(),
      binding: ProfilvendorBinding(),
    ),
    GetPage(
      name: _Paths.PRICELIST,
      page: () => const PricelistView(),
      binding: PricelistBinding(),
    ),
    GetPage(
      name: _Paths.HISTORYPOST,
      page: () => const HistorypostView(),
      binding: HistorypostBinding(),
    ),
    GetPage(
      name: _Paths.NOTIFICATION,
      page: () => const NotificationView(),
      binding: NotificationBinding(),
    ),
    GetPage(
      name: _Paths.WISHLIST,
      page: () => const WishlistView(),
      binding: WishlistBinding(),
    ),
    GetPage(
      name: _Paths.PRODUCTDETAIL,
      page: () => const ProductDetailView(),
      binding: ProductdetailBinding(),
    ),
    GetPage(
      name: _Paths.PROFILESETTING,
      page: () => const ProfilesettingView(),
      binding: ProfilesettingBinding(),
    ),
    GetPage(
      name: _Paths.LOCALISATIONSETTINGS,
      page: () => const LocalisationsettingsView(),
      binding: LocalisationsettingsBinding(),
    ),
    GetPage(
      name: _Paths.PAYMENTMODESETTINGS,
      page: () => const PaymentmodesettingsView(),
      binding: PaymentmodesettingsBinding(),
    ),
    GetPage(
      name: _Paths.HISTORYTRANSACTIONSETTINGS,
      page: () => const HistorytransactionsettingsView(),
      binding: HistorytransactionsettingsBinding(),
    ),
    GetPage(
      name: _Paths.HELPSUPPORT,
      page: () => const HelpsupportView(),
      binding: HelpsupportBinding(),
    ),
    GetPage(
      name: _Paths.CONTACTUS,
      page: () => const ContactusView(),
      binding: ContactusBinding(),
    ),
    GetPage(
      name: _Paths.FAQ,
      page: () => const FaqView(),
      binding: FaqBinding(),
    ),
    GetPage(
      name: _Paths.CACHESETTINGS,
      page: () => const CachesettingsView(),
      binding: CachesettingsBinding(),
    ),
    GetPage(
      name: _Paths.CHANGEPASSWORD,
      page: () => const ChangepasswordView(),
      binding: ChangepasswordBinding(),
    ),
    // GetPage(
    //   name: _Paths.DEVICESCONNECTED,
    //   page: () => const DevicesconnectedView(),
    //   binding: DevicesconnectedBinding(),
    // ),
    GetPage(
      name: _Paths.IMPORTCNI,
      page: () => const ImportcniView(),
      binding: ImportcniBinding(),
    ),
    GetPage(
      name: _Paths.OTP,
      page: () => const OtpView(),
      binding: OtpBinding(),
    ),
    GetPage(
      name: _Paths.APPLE_PHONE_VERIFICATION,
      page: () => const ApplePhoneVerificationView(),
      binding: ApplePhoneVerificationBinding(),
    ),
    GetPage(
      name: _Paths.APPLE_REGISTRATION,
      page: () => const AppleRegistrationView(),
      binding: AppleRegistrationBinding(),
    ),
    GetPage(
      name: _Paths.REGISTERSTEP1,
      page: () => const Registerstep1View(),
      binding: Registerstep1Binding(),
    ),
    GetPage(
      name: _Paths.REGISTERSTEP2,
      page: () => const Registerstep2View(),
      binding: Registerstep2Binding(),
    ),
    GetPage(
      name: _Paths.REGISTERDONE,
      page: () => const RegisterdoneView(),
      binding: RegisterdoneBinding(),
    ),
    GetPage(
      name: Routes.CATEGORIES,
      page: () => const CategoriesView(),
      binding: CategoriesBinding(),
    ),
    GetPage(
      name: _Paths.OTHERPROFILE,
      page: () => const OtherProfileView(),
      binding: OtherprofileBinding(),
    ),
    GetPage(
      name: _Paths.PREMIUM_PRODUCT,
      page: () => PremiumProductView(),
      binding: PremiumProductBinding(),
    ),
    GetPage(
      name: _Paths.MAPDECISION,
      page: () => const MapDecisionView(),
      binding: MapdecisionBinding(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: _Paths.SOUSCRIBTION,
      page: () => const SouscribtionView(),
      binding: SouscribtionBinding(),
    ),
    GetPage(
      name: _Paths.EDITPRODUCT,
      page: () => const EditProductView(),
      binding: EditProductBinding(),
    ),
    GetPage(
      name: _Paths.IMAGE_SEARCH,
      page: () => const ImageSearchView(),
      binding: ImageSearchBinding(),
    ),
    GetPage(
      name: _Paths.PASSWORD_RESET,
      page: () => const PasswordResetView(),
      binding: PasswordResetBinding(),
    ),
    GetPage(
      name: _Paths.RESET_OTP,
      page: () => const ResetOtpView(),
      binding: ResetOtpBinding(),
    ),
    GetPage(
      name: _Paths.RESET_PASSWORD,
      page: () => const ResetPasswordView(),
      binding: ResetPasswordBinding(),
    ),
    GetPage(
      name: _Paths.LITE_MAP,
      page: () => const LiteMapView(),
      binding: LiteMapBinding(),
    ),
    GetPage(
      name: _Paths.PACKAGE,
      page: () => const PackageView(),
      binding: PackageBinding(),
    ),
    GetPage(
      name: _Paths.MAINTENANCE,
      page: () => const MaintenanceView(),
      binding: MaintenanceBinding(),
    ),
    GetPage(
      name: _Paths.OFFLINE,
      page: () => const OfflineView(),
      binding: OfflineBinding(),
    ),
    GetPage(
      name: _Paths.DOCUMENT_TYPE_SELECTION,
      page: () => const DocumentTypeSelectionView(),
    ),
    GetPage(
      name: _Paths.CERTIFICATION_STEPS,
      page: () => const CertificationStepsView(),
      binding: CertificationStepsBinding(),
    ),
    GetPage(
      name: _Paths.CERTIFICATION_PHOTO,
      page: () => const CertificationPhotoView(),
    ),
  ];
}
