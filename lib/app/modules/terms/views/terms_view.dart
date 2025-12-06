import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import '../controllers/terms_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class TermsView extends GetView<TermsController> {
  const TermsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppThemeSystem.getBackgroundColor(context),
      appBar: AppBar(
        backgroundColor: AppThemeSystem.getSurfaceColor(context),
        elevation: AppThemeSystem.getElevation(context, ElevationType.low),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: AppThemeSystem.getPrimaryTextColor(context),
            size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                ? 24
                : 28,
          ),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'terms_of_use'.tr(),
          style: AppThemeSystem.getTextStyle(
            context,
            FontSizeType.h5,
            color: AppThemeSystem.getPrimaryTextColor(context),
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(context),
              _buildLastUpdate(context),
              _buildTermsSections(context),
              SizedBox(height: AppThemeSystem.getSectionSpacing(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      margin: EdgeInsets.all(AppThemeSystem.getElementSpacing(context)),
      padding: EdgeInsets.all(AppThemeSystem.getSectionSpacing(context)),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppThemeSystem.primaryColor.withValues(alpha: 0.15),
            AppThemeSystem.primaryColor.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(
            AppThemeSystem.getBorderRadius(context, BorderRadiusType.large)),
        border: Border.all(
          color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.gavel,
            color: AppThemeSystem.primaryColor,
            size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                ? 48
                : 56,
          ),
          SizedBox(height: AppThemeSystem.getElementSpacing(context)),
          Text(
            'terms_of_use'.tr(),
            style: AppThemeSystem.getTextStyle(
              context,
              FontSizeType.h4,
              color: AppThemeSystem.getPrimaryTextColor(context),
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppThemeSystem.getElementSpacing(context) / 2),
          Text(
            'please_read_carefully'.tr(),
            style: AppThemeSystem.getTextStyle(
              context,
              FontSizeType.body1,
              color: AppThemeSystem.getSecondaryTextColor(context),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildLastUpdate(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
          horizontal: AppThemeSystem.getElementSpacing(context)),
      child: Container(
        padding: EdgeInsets.all(AppThemeSystem.getElementSpacing(context)),
        margin:
            EdgeInsets.only(bottom: AppThemeSystem.getElementSpacing(context)),
        decoration: BoxDecoration(
          color: AppThemeSystem.getSurfaceColor(context),
          borderRadius: BorderRadius.circular(
              AppThemeSystem.getBorderRadius(context, BorderRadiusType.medium)),
          border: Border.all(color: AppThemeSystem.getBorderColor(context)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.update,
              color: AppThemeSystem.infoColor,
              size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                  ? 20
                  : 24,
            ),
            SizedBox(width: AppThemeSystem.getElementSpacing(context) / 2),
            Expanded(
              child: Text(
                '${'last_update'.tr()} : ${controller.lastUpdate}',
                style: AppThemeSystem.getTextStyle(
                  context,
                  FontSizeType.body2,
                  color: AppThemeSystem.getSecondaryTextColor(context),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTermsSections(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
          horizontal: AppThemeSystem.getElementSpacing(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(
              left: AppThemeSystem.getElementSpacing(context) / 4,
              bottom: AppThemeSystem.getElementSpacing(context),
            ),
            child: Text(
              'terms_sections'.tr(),
              style: AppThemeSystem.getTextStyle(
                context,
                FontSizeType.h5,
                color: AppThemeSystem.getPrimaryTextColor(context),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ...controller.termsData
              .map((section) => _buildTermsSection(context, section)),
        ],
      ),
    );
  }

  Widget _buildTermsSection(
      BuildContext context, Map<String, dynamic> section) {
    return Card(
      margin:
          EdgeInsets.only(bottom: AppThemeSystem.getElementSpacing(context)),
      color: AppThemeSystem.getSurfaceColor(context),
      elevation: AppThemeSystem.getElevation(context, ElevationType.low),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(
            AppThemeSystem.getBorderRadius(context, BorderRadiusType.medium)),
        side: BorderSide(
          color: AppThemeSystem.getBorderColor(context),
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
        ),
        child: ExpansionTile(
          tilePadding: EdgeInsets.symmetric(
            horizontal: AppThemeSystem.getElementSpacing(context),
            vertical: AppThemeSystem.getElementSpacing(context) / 2,
          ),
          leading: Container(
            padding:
                EdgeInsets.all(AppThemeSystem.getElementSpacing(context) / 2),
            decoration: BoxDecoration(
              color: _getSectionColor(section['title']!).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(
                  AppThemeSystem.getBorderRadius(
                      context, BorderRadiusType.small)),
            ),
            child: Icon(
              _getSectionIcon(section['title']!),
              color: _getSectionColor(section['title']!),
              size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                  ? 20
                  : 24,
            ),
          ),
          title: Text(
            section['title']!,
            style: AppThemeSystem.getTextStyle(
              context,
              FontSizeType.body1,
              color: AppThemeSystem.getPrimaryTextColor(context),
              fontWeight: FontWeight.bold,
            ),
          ),
          subtitle: Text(
            _getSectionSubtitle(section['title']!),
            style: AppThemeSystem.getTextStyle(
              context,
              FontSizeType.caption,
              color: AppThemeSystem.getSecondaryTextColor(context),
            ),
          ),
          children: [
            Container(
              width: double.infinity,
              margin: EdgeInsets.symmetric(
                horizontal: AppThemeSystem.getElementSpacing(context),
                vertical: AppThemeSystem.getElementSpacing(context) / 2,
              ),
              padding:
                  EdgeInsets.all(AppThemeSystem.getElementSpacing(context)),
              decoration: BoxDecoration(
                color: AppThemeSystem.getBackgroundColor(context),
                borderRadius: BorderRadius.circular(
                    AppThemeSystem.getBorderRadius(
                        context, BorderRadiusType.medium)),
                border:
                    Border.all(color: AppThemeSystem.getBorderColor(context)),
              ),
              child: Text(
                section['content']!,
                style: AppThemeSystem.getTextStyle(
                  context,
                  FontSizeType.body2,
                  color: AppThemeSystem.getPrimaryTextColor(context),
                  height: 1.6,
                ),
              ),
            ),
            SizedBox(height: AppThemeSystem.getElementSpacing(context) / 2),
          ],
        ),
      ),
    );
  }

  IconData _getSectionIcon(String title) {
    // Map section titles to appropriate icons
    if (title.toLowerCase().contains('acceptation') ||
        title.toLowerCase().contains('acceptance')) {
      return Icons.check_circle;
    } else if (title.toLowerCase().contains('utilisation') ||
        title.toLowerCase().contains('usage')) {
      return Icons.settings;
    } else if (title.toLowerCase().contains('compte') ||
        title.toLowerCase().contains('account')) {
      return Icons.account_circle;
    } else if (title.toLowerCase().contains('contenu') ||
        title.toLowerCase().contains('content')) {
      return Icons.article;
    } else if (title.toLowerCase().contains('paiement') ||
        title.toLowerCase().contains('payment')) {
      return Icons.payment;
    } else if (title.toLowerCase().contains('responsabilité') ||
        title.toLowerCase().contains('liability')) {
      return Icons.gavel;
    } else if (title.toLowerCase().contains('modification') ||
        title.toLowerCase().contains('changes')) {
      return Icons.edit;
    } else if (title.toLowerCase().contains('contact') ||
        title.toLowerCase().contains('support')) {
      return Icons.contact_support;
    } else if (title.toLowerCase().contains('sécurité') ||
        title.toLowerCase().contains('security')) {
      return Icons.security;
    } else {
      return Icons.description;
    }
  }

  Color _getSectionColor(String title) {
    // Map section titles to appropriate colors
    if (title.toLowerCase().contains('acceptation') ||
        title.toLowerCase().contains('acceptance')) {
      return AppThemeSystem.successColor;
    } else if (title.toLowerCase().contains('utilisation') ||
        title.toLowerCase().contains('usage')) {
      return AppThemeSystem.primaryColor;
    } else if (title.toLowerCase().contains('compte') ||
        title.toLowerCase().contains('account')) {
      return AppThemeSystem.infoColor;
    } else if (title.toLowerCase().contains('contenu') ||
        title.toLowerCase().contains('content')) {
      return AppThemeSystem.tertiaryColor;
    } else if (title.toLowerCase().contains('paiement') ||
        title.toLowerCase().contains('payment')) {
      return AppThemeSystem.warningColor;
    } else if (title.toLowerCase().contains('responsabilité') ||
        title.toLowerCase().contains('liability')) {
      return AppThemeSystem.errorColor;
    } else if (title.toLowerCase().contains('modification') ||
        title.toLowerCase().contains('changes')) {
      return AppThemeSystem.secondaryColor;
    } else if (title.toLowerCase().contains('contact') ||
        title.toLowerCase().contains('support')) {
      return AppThemeSystem.infoColor;
    } else if (title.toLowerCase().contains('sécurité') ||
        title.toLowerCase().contains('security')) {
      return AppThemeSystem.successColor;
    } else {
      return AppThemeSystem.primaryColor;
    }
  }

  String _getSectionSubtitle(String title) {
    // Map section titles to appropriate subtitles
    if (title.toLowerCase().contains('acceptation') ||
        title.toLowerCase().contains('acceptance')) {
      return 'terms_acceptance_subtitle'.tr();
    } else if (title.toLowerCase().contains('utilisation') ||
        title.toLowerCase().contains('usage')) {
      return 'service_usage_rules'.tr();
    } else if (title.toLowerCase().contains('compte') ||
        title.toLowerCase().contains('account')) {
      return 'account_management_terms'.tr();
    } else if (title.toLowerCase().contains('contenu') ||
        title.toLowerCase().contains('content')) {
      return 'content_guidelines'.tr();
    } else if (title.toLowerCase().contains('paiement') ||
        title.toLowerCase().contains('payment')) {
      return 'payment_terms_conditions'.tr();
    } else if (title.toLowerCase().contains('responsabilité') ||
        title.toLowerCase().contains('liability')) {
      return 'liability_limitations'.tr();
    } else if (title.toLowerCase().contains('modification') ||
        title.toLowerCase().contains('changes')) {
      return 'terms_modification_policy'.tr();
    } else if (title.toLowerCase().contains('contact') ||
        title.toLowerCase().contains('support')) {
      return 'contact_information'.tr();
    } else if (title.toLowerCase().contains('sécurité') ||
        title.toLowerCase().contains('security')) {
      return 'security_measures'.tr();
    } else {
      return 'detailed_information'.tr();
    }
  }
}
