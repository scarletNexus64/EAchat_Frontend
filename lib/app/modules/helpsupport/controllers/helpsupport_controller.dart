import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:url_launcher/url_launcher_string.dart';

class HelpsupportController extends GetxController {
  final RxList<Map<String, dynamic>> helpCategories = <Map<String, dynamic>>[
    {
      'title': 'help_category_getting_started'.tr(),
      'icon': Icons.rocket_launch,
      'items': [
        'help_item_create_account'.tr(),
        'help_item_modify_profile'.tr(),
        'help_item_publish_product'.tr(),
        'help_item_select_location'.tr(),
        'help_item_choose_category'.tr(),
      ]
    },
    {
      'title': 'help_category_account_verification'.tr(),
      'icon': Icons.verified_user,
      'items': [
        'help_item_verify_account'.tr(),
        'help_item_get_free_coupons'.tr(),
        'help_item_store_verification'.tr(),
        'help_item_website_verification'.tr(),
        'help_item_verification_benefits'.tr(),
      ]
    },
    {
      'title': 'help_category_manage_publications'.tr(),
      'icon': Icons.inventory,
      'items': [
        'help_item_free_account_limits'.tr(),
        'help_item_manage_storage'.tr(),
        'help_item_boost_publications'.tr(),
        'help_item_delete_modify_article'.tr(),
        'help_item_add_multiple_images'.tr(),
      ]
    },
    {
      'title': 'help_category_search_navigation'.tr(),
      'icon': Icons.search,
      'items': [
        'help_item_search_by_image'.tr(),
        'help_item_voice_search'.tr(),
        'help_item_description_search'.tr(),
        'help_item_use_map'.tr(),
        'help_item_filter_results'.tr(),
      ]
    },
    {
      'title': 'help_category_free_features'.tr(),
      'icon': Icons.card_giftcard,
      'items': [
        'help_item_understanding_coupons'.tr(),
        'help_item_storage_benefits'.tr(),
        'help_item_certification_advantages'.tr(),
        'help_item_boost_explained'.tr(),
        'help_item_no_payment_required'.tr(),
      ]
    },
    {
      'title': 'help_category_messaging_contacts'.tr(),
      'icon': Icons.chat,
      'items': [
        'help_item_contact_seller'.tr(),
        'help_item_reply_messages'.tr(),
        'help_item_communication_tips'.tr(),
        'help_item_report_user'.tr(),
        'help_item_block_user'.tr(),
      ]
    },
    {
      'title': 'help_category_technical_issues'.tr(),
      'icon': Icons.build,
      'items': [
        'help_item_app_not_responding'.tr(),
        'help_item_connection_issues'.tr(),
        'help_item_geolocation_issues'.tr(),
        'help_item_verification_errors'.tr(),
        'help_item_app_update'.tr(),
      ]
    }
  ].obs;

  final RxList<Map<String, dynamic>> faqItems = <Map<String, dynamic>>[
    {
      'question': 'faq_question_free_coupons'.tr(),
      'answer': 'faq_answer_free_coupons'.tr()
    },
    {
      'question': 'faq_question_no_payment'.tr(),
      'answer': 'faq_answer_no_payment'.tr()
    },
    {
      'question': 'faq_question_verification'.tr(),
      'answer': 'faq_answer_verification'.tr()
    },
    {
      'question': 'faq_question_verified_benefits'.tr(),
      'answer': 'faq_answer_verified_benefits'.tr()
    },
    {
      'question': 'faq_question_image_search'.tr(),
      'answer': 'faq_answer_image_search'.tr()
    },
    {
      'question': 'faq_question_no_transactions'.tr(),
      'answer': 'faq_answer_no_transactions'.tr()
    },
  ].obs;

  final RxBool isSearching = false.obs;
  final searchController = TextEditingController();
  final RxList<Map<String, dynamic>> searchResults =
      <Map<String, dynamic>>[].obs;
  final RxList<String> searchHistory = <String>[].obs;

  void search(String query) {
    if (query.isEmpty) {
      searchResults.clear();
      return;
    }

    final results = <Map<String, dynamic>>[];

    // Recherche dans les catégories
    for (var category in helpCategories) {
      for (var item in category['items']) {
        if (item.toLowerCase().contains(query.toLowerCase())) {
          results.add({
            'title': item,
            'category': category['title'],
            'icon': category['icon'],
          });
        }
      }
    }

    // Recherche dans la FAQ
    for (var faq in faqItems) {
      if (faq['question'].toLowerCase().contains(query.toLowerCase())) {
        results.add({
          'title': faq['question'],
          'category': 'FAQ',
          'icon': Icons.question_answer,
        });
      }
    }

    searchResults.value = results;
    addToSearchHistory(query);
  }

  void contactSupport() {
    Get.bottomSheet(
      _buildContactSupportBottomSheet(),
      isScrollControlled: true,
    );
  }

  Widget _buildContactSupportBottomSheet() {
    final context = Get.context!;

    return Container(
      padding: EdgeInsets.all(AppThemeSystem.getSectionSpacing(context)),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.65,
      ),
      decoration: BoxDecoration(
        color: AppThemeSystem.getSurfaceColor(context),
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(
              AppThemeSystem.getBorderRadius(context, BorderRadiusType.large)),
        ),
        boxShadow: [
          BoxShadow(
            color: AppThemeSystem.blackColor.withValues(alpha: 0.1),
            blurRadius:
                AppThemeSystem.getElevation(context, ElevationType.high),
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle indicator
          Container(
            width: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                ? 40
                : 50,
            height: 4,
            margin: EdgeInsets.only(
                bottom: AppThemeSystem.getElementSpacing(context)),
            decoration: BoxDecoration(
              color: AppThemeSystem.getSecondaryTextColor(context)
                  .withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(
                    AppThemeSystem.getElementSpacing(context) / 1.5),
                decoration: BoxDecoration(
                  color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(
                      AppThemeSystem.getBorderRadius(
                          context, BorderRadiusType.medium)),
                ),
                child: Icon(
                  Icons.support_agent,
                  color: AppThemeSystem.primaryColor,
                  size:
                      AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                          ? 24
                          : 28,
                ),
              ),
              SizedBox(width: AppThemeSystem.getElementSpacing(context)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'contact_support'.tr(),
                      style: AppThemeSystem.getTextStyle(
                        context,
                        FontSizeType.h5,
                        color: AppThemeSystem.getPrimaryTextColor(context),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(
                        height: AppThemeSystem.getElementSpacing(context) / 4),
                    Text(
                      'choose_contact_method'.tr(),
                      style: AppThemeSystem.getTextStyle(
                        context,
                        FontSizeType.body2,
                        color: AppThemeSystem.getSecondaryTextColor(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: AppThemeSystem.getSectionSpacing(context)),

          // Contact options
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _buildContactOption(
                    context,
                    icon: Icons.chat_bubble,
                    title: 'contact_whatsapp'.tr(),
                    subtitle: '+237 683 632 915',
                    color: const Color(0xFF25D366), // WhatsApp green
                    onTap: () {
                      Get.back();
                      launchWhatsApp('+237620721366');
                    },
                  ),
                  SizedBox(height: AppThemeSystem.getElementSpacing(context)),
                  _buildContactOption(
                    context,
                    icon: Icons.mail,
                    title: 'contact_email'.tr(),
                    subtitle: 'ngomamarket@gmail.com',
                    color: AppThemeSystem.infoColor,
                    onTap: () {
                      Get.back();
                      launchEmail('ngomamarket@gmail.com');
                    },
                  ),
                  SizedBox(height: AppThemeSystem.getElementSpacing(context)),
                  _buildContactOption(
                    context,
                    icon: Icons.phone,
                    title: 'contact_phone'.tr(),
                    subtitle: '+237 683 632 915',
                    color: AppThemeSystem.successColor,
                    onTap: () {
                      Get.back();
                      launchPhone('+237620721366');
                    },
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: AppThemeSystem.getSectionSpacing(context)),

          // Cancel button
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () => Get.back(),
              style: TextButton.styleFrom(
                padding: EdgeInsets.symmetric(
                    vertical: AppThemeSystem.getElementSpacing(context)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                      AppThemeSystem.getBorderRadius(
                          context, BorderRadiusType.medium)),
                  side:
                      BorderSide(color: AppThemeSystem.getBorderColor(context)),
                ),
              ),
              child: Text(
                'cancel'.tr(),
                style: AppThemeSystem.getTextStyle(
                  context,
                  FontSizeType.button,
                  color: AppThemeSystem.getSecondaryTextColor(context),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppThemeSystem.getBackgroundColor(context),
        borderRadius: BorderRadius.circular(
            AppThemeSystem.getBorderRadius(context, BorderRadiusType.medium)),
        border: Border.all(color: AppThemeSystem.getBorderColor(context)),
      ),
      child: ListTile(
        contentPadding:
            EdgeInsets.all(AppThemeSystem.getElementSpacing(context)),
        leading: Container(
          padding:
              EdgeInsets.all(AppThemeSystem.getElementSpacing(context) / 1.5),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppThemeSystem.getBorderRadius(
                context, BorderRadiusType.small)),
          ),
          child: Icon(
            icon,
            color: color,
            size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                ? 24
                : 28,
          ),
        ),
        title: Text(
          title,
          style: AppThemeSystem.getTextStyle(
            context,
            FontSizeType.body1,
            color: AppThemeSystem.getPrimaryTextColor(context),
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: AppThemeSystem.getTextStyle(
            context,
            FontSizeType.body2,
            color: AppThemeSystem.getSecondaryTextColor(context),
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios,
          color: AppThemeSystem.getSecondaryTextColor(context),
          size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
              ? 16
              : 20,
        ),
        onTap: onTap,
      ),
    );
  }

  void launchWhatsApp(String phoneNumber) async {
    // Supprimer le "+" au début si présent pour le format WhatsApp
    if (phoneNumber.startsWith('+')) {
      phoneNumber = phoneNumber.substring(1);
    }
    final url = 'https://wa.me/$phoneNumber';

    try {
      if (await canLaunchUrlString(url)) {
        await launchUrlString(url, mode: LaunchMode.externalApplication);
      } else {
        Get.snackbar(
          'error'.tr(),
          'error_open_whatsapp'.tr(),
          backgroundColor: Colors.red,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (e) {
      Get.snackbar(
        'error'.tr(),
        e.toString(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void launchEmail(String emailAddress) async {
    final url = 'mailto:$emailAddress?subject=Support%20NGOMA';

    try {
      if (await canLaunchUrlString(url)) {
        await launchUrlString(url, mode: LaunchMode.externalApplication);
      } else {
        Get.snackbar(
          'error'.tr(),
          'error_open_mail'.tr(),
          backgroundColor: Colors.red,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (e) {
      Get.snackbar(
        'error'.tr(),
        e.toString(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void launchPhone(String phoneNumber) async {
    final url = 'tel:$phoneNumber';

    try {
      if (await canLaunchUrlString(url)) {
        await launchUrlString(url, mode: LaunchMode.externalApplication);
      } else {
        Get.snackbar(
          'error'.tr(),
          'error_open_phone'.tr(),
          backgroundColor: Colors.red,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (e) {
      Get.snackbar(
        'error'.tr(),
        e.toString(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void openHelpArticle(String title, String category) {
    final context = Get.context!;
    String content = _getHelpContent(title, category);

    Get.bottomSheet(
      Container(
        padding: EdgeInsets.all(AppThemeSystem.getSectionSpacing(context)),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        decoration: BoxDecoration(
          color: AppThemeSystem.getSurfaceColor(context),
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppThemeSystem.getBorderRadius(
                context, BorderRadiusType.large)),
          ),
          boxShadow: [
            BoxShadow(
              color: AppThemeSystem.blackColor.withValues(alpha: 0.1),
              blurRadius:
                  AppThemeSystem.getElevation(context, ElevationType.high),
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle indicator
            Container(
              width: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                  ? 40
                  : 50,
              height: 4,
              margin: EdgeInsets.only(
                  bottom: AppThemeSystem.getElementSpacing(context)),
              decoration: BoxDecoration(
                color: AppThemeSystem.getSecondaryTextColor(context)
                    .withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(
                              AppThemeSystem.getElementSpacing(context) / 1.5),
                          decoration: BoxDecoration(
                            color:
                                AppThemeSystem.infoColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(
                                AppThemeSystem.getBorderRadius(
                                    context, BorderRadiusType.medium)),
                          ),
                          child: Icon(
                            Icons.help_outline,
                            color: AppThemeSystem.infoColor,
                            size: AppThemeSystem.getDeviceType(context) ==
                                    DeviceType.mobile
                                ? 24
                                : 28,
                          ),
                        ),
                        SizedBox(
                            width: AppThemeSystem.getElementSpacing(context)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: AppThemeSystem.getTextStyle(
                                  context,
                                  FontSizeType.h6,
                                  color: AppThemeSystem.getPrimaryTextColor(
                                      context),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(
                                  height: AppThemeSystem.getElementSpacing(
                                          context) /
                                      4),
                              Text(
                                '${'category_label'.tr()} $category',
                                style: AppThemeSystem.getTextStyle(
                                  context,
                                  FontSizeType.caption,
                                  color: AppThemeSystem.getSecondaryTextColor(
                                      context),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    SizedBox(height: AppThemeSystem.getSectionSpacing(context)),

                    // Content
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(
                          AppThemeSystem.getElementSpacing(context)),
                      decoration: BoxDecoration(
                        color: AppThemeSystem.getBackgroundColor(context),
                        borderRadius: BorderRadius.circular(
                            AppThemeSystem.getBorderRadius(
                                context, BorderRadiusType.medium)),
                        border: Border.all(
                            color: AppThemeSystem.getBorderColor(context)),
                      ),
                      child: Text(
                        content,
                        style: AppThemeSystem.getTextStyle(
                          context,
                          FontSizeType.body2,
                          color: AppThemeSystem.getPrimaryTextColor(context),
                          height: 1.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: AppThemeSystem.getSectionSpacing(context)),

            // Close button
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Get.back(),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.symmetric(
                      vertical: AppThemeSystem.getElementSpacing(context)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                        AppThemeSystem.getBorderRadius(
                            context, BorderRadiusType.medium)),
                    side: BorderSide(
                        color: AppThemeSystem.getBorderColor(context)),
                  ),
                ),
                child: Text(
                  'close'.tr(),
                  style: AppThemeSystem.getTextStyle(
                    context,
                    FontSizeType.button,
                    color: AppThemeSystem.getSecondaryTextColor(context),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }

  // Base de connaissances pour les articles d'aide
  String _getHelpContent(String title, String category) {
    // Essayer de trouver une clé de contenu d'aide correspondante
    String contentKey = _getContentKeyFromTitle(title);

    // Essayer de récupérer le contenu traduit
    String translatedContent = contentKey.tr();

    // Si la traduction existe et n'est pas la clé elle-même, retourner le contenu
    if (translatedContent != contentKey) {
      return translatedContent;
    }

    // Retourner le message par défaut si aucun contenu spécifique n'est trouvé
    return '${'help_article_in_progress'.tr()}\n\n${'help_article_contact_support'.tr().replaceAll('{title}', title)}';
  }

  // Méthode pour gérer les retours utilisateur
  void submitFeedback(String articleTitle, bool wasHelpful) {
    Get.back(); // Ferme d'abord la fenêtre d'article
    Get.snackbar(
      'thanks_for_feedback'.tr(),
      wasHelpful ? 'glad_to_help'.tr() : 'will_improve_section'.tr(),
      backgroundColor: wasHelpful ? Colors.green : Colors.orange,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
      duration: Duration(seconds: 3),
    );
  }

  // Méthode pour partager un article
  void shareArticle(String articleTitle) {
    // TODO: Implémenter le partage avec package share_plus
    Get.snackbar(
      'share'.tr(),
      'share_feature_coming'.tr(),
      backgroundColor: AppThemeSystem.primaryColor,
      colorText: AppThemeSystem.whiteColor,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  void addToSearchHistory(String query) {
    if (query.isNotEmpty && !searchHistory.contains(query)) {
      searchHistory.insert(0, query);
      if (searchHistory.length > 5) {
        searchHistory.removeLast();
      }
    }
  }

  void clearSearchHistory() {
    searchHistory.clear();
  }

  // Méthode pour convertir un titre d'article en clé de contenu
  String _getContentKeyFromTitle(String title) {
    // Mapping des titres vers les clés de contenu
    Map<String, String> titleToContentKey = {
      'help_item_create_account'.tr(): 'help_content_create_account',
      'help_item_modify_profile'.tr(): 'help_content_modify_profile',
      'help_item_publish_product'.tr(): 'help_content_publish_product',
      'help_item_select_location'.tr(): 'help_content_select_location',
      'help_item_choose_category'.tr(): 'help_content_choose_category',
      'help_item_account_difference'.tr(): 'help_content_account_difference',
      'help_item_get_classic_cert'.tr(): 'help_content_get_classic_cert',
      'help_item_get_vip_cert'.tr(): 'help_content_get_vip_cert',
      'help_item_get_eco_cert'.tr(): 'help_content_get_eco_cert',
      'help_item_certification_benefits'.tr():
          'help_content_certification_benefits',
      'help_item_free_account_limits'.tr(): 'help_content_free_account_limits',
      'help_item_manage_storage'.tr(): 'help_content_manage_storage',
      'help_item_boost_publications'.tr(): 'help_content_boost_publications',
      'help_item_delete_modify_article'.tr():
          'help_content_delete_modify_article',
      'help_item_add_multiple_images'.tr(): 'help_content_add_multiple_images',
      'help_item_search_by_image'.tr(): 'help_content_search_by_image',
      'help_item_voice_search'.tr(): 'help_content_voice_search',
      'help_item_description_search'.tr(): 'help_content_description_search',
      'help_item_use_map'.tr(): 'help_content_use_map',
      'help_item_filter_results'.tr(): 'help_content_filter_results',
      'help_item_subscribe_storage'.tr(): 'help_content_subscribe_storage',
      'help_item_pay_orange_money'.tr(): 'help_content_pay_orange_money',
      'help_item_pay_mtn_money'.tr(): 'help_content_pay_mtn_money',
      'help_item_access_invoices'.tr(): 'help_content_access_invoices',
      'help_item_manage_subscriptions'.tr():
          'help_content_manage_subscriptions',
      'help_item_contact_seller'.tr(): 'help_content_contact_seller',
      'help_item_reply_messages'.tr(): 'help_content_reply_messages',
      'help_item_communication_tips'.tr(): 'help_content_communication_tips',
      'help_item_report_user'.tr(): 'help_content_report_user',
      'help_item_block_user'.tr(): 'help_content_block_user',
      'help_item_app_not_responding'.tr(): 'help_content_app_not_responding',
      'help_item_connection_issues'.tr(): 'help_content_connection_issues',
      'help_item_geolocation_issues'.tr(): 'help_content_geolocation_issues',
      'help_item_payment_errors'.tr(): 'help_content_payment_errors',
      'help_item_app_update'.tr(): 'help_content_app_update',
    };

    return titleToContentKey[title] ?? 'help_content_default';
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }
}
