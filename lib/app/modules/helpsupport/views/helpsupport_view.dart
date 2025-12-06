import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import '../controllers/helpsupport_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class HelpsupportView extends GetView<HelpsupportController> {
  const HelpsupportView({super.key});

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
          'help_center'.tr(),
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
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(context),
                    _buildSearchBar(context),
                    GetBuilder<HelpsupportController>(
                        id: 'content_section',
                        builder: (_) {
                          if (controller.isSearching.value) {
                            if (controller.searchController.text.isNotEmpty &&
                                controller.searchResults.isEmpty) {
                              return _buildNoResults(context);
                            }
                            return _buildSearchResults(context);
                          } else {
                            return _buildMainContent(context);
                          }
                        }),
                    SizedBox(
                        height: AppThemeSystem.getSectionSpacing(context) * 2),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: controller.contactSupport,
        backgroundColor: AppThemeSystem.primaryColor,
        child: Icon(
          Icons.headset_mic,
          color: AppThemeSystem.whiteColor,
          size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
              ? 24
              : 28,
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
            Icons.help_outline,
            color: AppThemeSystem.primaryColor,
            size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                ? 48
                : 56,
          ),
          SizedBox(height: AppThemeSystem.getElementSpacing(context)),
          Text(
            'how_can_we_help'.tr(),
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
            'find_answers_ngoma'.tr(),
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

  Widget _buildSearchBar(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(
          horizontal: AppThemeSystem.getElementSpacing(context)),
      decoration: BoxDecoration(
        color: AppThemeSystem.getSurfaceColor(context),
        borderRadius: BorderRadius.circular(
            AppThemeSystem.getBorderRadius(context, BorderRadiusType.medium)),
        border: Border.all(color: AppThemeSystem.getBorderColor(context)),
      ),
      child: TextField(
        controller: controller.searchController,
        style: AppThemeSystem.getTextStyle(
          context,
          FontSizeType.body2,
          color: AppThemeSystem.getPrimaryTextColor(context),
        ),
        onChanged: (value) {
          controller.isSearching.value = value.isNotEmpty;
          controller.search(value);
          controller.update(['content_section']);
        },
        decoration: InputDecoration(
          hintText: 'search_help'.tr(),
          hintStyle: AppThemeSystem.getTextStyle(
            context,
            FontSizeType.body2,
            color: AppThemeSystem.getSecondaryTextColor(context),
          ),
          prefixIcon: Icon(
            Icons.search,
            color: AppThemeSystem.getSecondaryTextColor(context),
            size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                ? 20
                : 24,
          ),
          suffixIcon: GetBuilder<HelpsupportController>(
            id: 'search_clear',
            builder: (_) => controller.searchController.text.isNotEmpty
                ? IconButton(
                    icon: Icon(
                      Icons.clear,
                      color: AppThemeSystem.getSecondaryTextColor(context),
                      size: AppThemeSystem.getDeviceType(context) ==
                              DeviceType.mobile
                          ? 20
                          : 24,
                    ),
                    onPressed: () {
                      controller.searchController.clear();
                      controller.isSearching.value = false;
                      controller.searchResults.clear();
                      controller.update(['content_section', 'search_clear']);
                    },
                  )
                : const SizedBox(),
          ),
          border: InputBorder.none,
          contentPadding:
              EdgeInsets.all(AppThemeSystem.getElementSpacing(context)),
        ),
      ),
    );
  }

  Widget _buildNoResults(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(AppThemeSystem.getSectionSpacing(context) * 2),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                  ? 64
                  : 72,
              color: AppThemeSystem.getSecondaryTextColor(context)
                  .withValues(alpha: 0.5),
            ),
            SizedBox(height: AppThemeSystem.getElementSpacing(context)),
            Text(
              'no_results_found'.tr(),
              style: AppThemeSystem.getTextStyle(
                context,
                FontSizeType.h6,
                color: AppThemeSystem.getPrimaryTextColor(context),
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppThemeSystem.getElementSpacing(context) / 2),
            Text(
              'try_other_keywords_contact'.tr(),
              style: AppThemeSystem.getTextStyle(
                context,
                FontSizeType.body2,
                color: AppThemeSystem.getSecondaryTextColor(context),
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppThemeSystem.getElementSpacing(context) * 1.5),
            ElevatedButton.icon(
              onPressed: controller.contactSupport,
              icon: Icon(
                Icons.contact_support,
                size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                    ? 20
                    : 24,
              ),
              label: Text(
                'contact_support'.tr(),
                style: AppThemeSystem.getTextStyle(
                  context,
                  FontSizeType.button,
                  fontWeight: FontWeight.w500,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppThemeSystem.primaryColor,
                foregroundColor: AppThemeSystem.whiteColor,
                padding: EdgeInsets.symmetric(
                  horizontal: AppThemeSystem.getElementSpacing(context),
                  vertical: AppThemeSystem.getElementSpacing(context) * 0.75,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                      AppThemeSystem.getBorderRadius(
                          context, BorderRadiusType.medium)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResults(BuildContext context) {
    final List<Map<String, dynamic>> results =
        List<Map<String, dynamic>>.from(controller.searchResults);

    if (results.isEmpty) {
      return const SizedBox();
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final result = results[index];
        return Container(
          margin: EdgeInsets.symmetric(
            horizontal: AppThemeSystem.getElementSpacing(context),
            vertical: AppThemeSystem.getElementSpacing(context) / 3,
          ),
          decoration: BoxDecoration(
            color: AppThemeSystem.getSurfaceColor(context),
            borderRadius: BorderRadius.circular(AppThemeSystem.getBorderRadius(
                context, BorderRadiusType.medium)),
            border: Border.all(
              color: AppThemeSystem.getBorderColor(context),
            ),
          ),
          child: ListTile(
            leading: Icon(
              result['icon'],
              color: AppThemeSystem.primaryColor,
              size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                  ? 24
                  : 28,
            ),
            title: Text(
              result['title'],
              style: AppThemeSystem.getTextStyle(
                context,
                FontSizeType.body1,
                color: AppThemeSystem.getPrimaryTextColor(context),
                fontWeight: FontWeight.w500,
              ),
            ),
            subtitle: Text(
              result['category'],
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
            onTap: () {
              controller.openHelpArticle(result['title'], result['category']);
            },
          ),
        );
      },
    );
  }

  Widget _buildMainContent(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(AppThemeSystem.getElementSpacing(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildCategories(context),
          SizedBox(height: AppThemeSystem.getSectionSpacing(context)),
          _buildFAQSection(context),
          SizedBox(height: AppThemeSystem.getSectionSpacing(context)),
          _buildContactCard(context),
        ],
      ),
    );
  }

  Widget _buildCategories(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(
            left: AppThemeSystem.getElementSpacing(context) / 4,
            bottom: AppThemeSystem.getElementSpacing(context),
          ),
          child: Text(
            'categories'.tr(),
            style: AppThemeSystem.getTextStyle(
              context,
              FontSizeType.h5,
              color: AppThemeSystem.getPrimaryTextColor(context),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        GetBuilder<HelpsupportController>(
            id: 'categories',
            builder: (_) {
              final List<Map<String, dynamic>> categories =
                  List<Map<String, dynamic>>.from(controller.helpCategories);

              return Column(
                children: categories
                    .map((category) => _buildCategoryCard(
                        context, Map<String, dynamic>.from(category)))
                    .toList(),
              );
            }),
      ],
    );
  }

  Widget _buildCategoryCard(
      BuildContext context, Map<String, dynamic> category) {
    return Card(
      key: ValueKey('category_${category['title']}'),
      margin: EdgeInsets.only(
          bottom: AppThemeSystem.getElementSpacing(context) * 0.75),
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
          leading: Icon(
            category['icon'],
            color: AppThemeSystem.primaryColor,
            size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                ? 24
                : 28,
          ),
          title: Text(
            category['title'],
            style: AppThemeSystem.getTextStyle(
              context,
              FontSizeType.body1,
              color: AppThemeSystem.getPrimaryTextColor(context),
              fontWeight: FontWeight.bold,
            ),
          ),
          children: [
            ListView.builder(
              key: ValueKey('category_items_${category['title']}'),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: (category['items'] as List).length,
              itemBuilder: (context, index) {
                final String item = (category['items'] as List)[index];
                return ListTile(
                  key: ValueKey('item_${category['title']}_$index'),
                  title: Text(
                    item,
                    style: AppThemeSystem.getTextStyle(
                      context,
                      FontSizeType.body2,
                      color: AppThemeSystem.getPrimaryTextColor(context),
                    ),
                  ),
                  trailing: Icon(
                    Icons.arrow_forward_ios,
                    color: AppThemeSystem.getSecondaryTextColor(context),
                    size: AppThemeSystem.getDeviceType(context) ==
                            DeviceType.mobile
                        ? 16
                        : 20,
                  ),
                  onTap: () {
                    controller.openHelpArticle(
                      item,
                      category['title'],
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFAQSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(
            left: AppThemeSystem.getElementSpacing(context) / 4,
            bottom: AppThemeSystem.getElementSpacing(context),
          ),
          child: Text(
            'frequent_questions'.tr(),
            style: AppThemeSystem.getTextStyle(
              context,
              FontSizeType.h5,
              color: AppThemeSystem.getPrimaryTextColor(context),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        GetBuilder<HelpsupportController>(
            id: 'faq',
            builder: (_) {
              final List<Map<String, dynamic>> faqItems =
                  List<Map<String, dynamic>>.from(controller.faqItems);

              return Column(
                children: faqItems
                    .map((faq) =>
                        _buildFAQCard(context, Map<String, dynamic>.from(faq)))
                    .toList(),
              );
            }),
      ],
    );
  }

  Widget _buildFAQCard(BuildContext context, Map<String, dynamic> faq) {
    return Card(
      key: ValueKey('faq_${faq['question']}'),
      margin: EdgeInsets.only(
          bottom: AppThemeSystem.getElementSpacing(context) * 0.75),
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
          title: Text(
            faq['question'],
            style: AppThemeSystem.getTextStyle(
              context,
              FontSizeType.body1,
              color: AppThemeSystem.getPrimaryTextColor(context),
              fontWeight: FontWeight.bold,
            ),
          ),
          children: [
            Padding(
              padding:
                  EdgeInsets.all(AppThemeSystem.getElementSpacing(context)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    faq['answer'],
                    style: AppThemeSystem.getTextStyle(
                      context,
                      FontSizeType.body2,
                      color: AppThemeSystem.getPrimaryTextColor(context),
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactCard(BuildContext context) {
    return Card(
      color: AppThemeSystem.getSurfaceColor(context),
      elevation: AppThemeSystem.getElevation(context, ElevationType.medium),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(
            AppThemeSystem.getBorderRadius(context, BorderRadiusType.medium)),
        side: BorderSide(
          color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
        ),
      ),
      child: InkWell(
        onTap: controller.contactSupport,
        borderRadius: BorderRadius.circular(
            AppThemeSystem.getBorderRadius(context, BorderRadiusType.medium)),
        child: Padding(
          padding: EdgeInsets.all(AppThemeSystem.getElementSpacing(context)),
          child: Row(
            children: [
              Container(
                width:
                    AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                        ? 56
                        : 64,
                height:
                    AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                        ? 56
                        : 64,
                decoration: BoxDecoration(
                  color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(
                    AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                        ? 28
                        : 32,
                  ),
                ),
                child: Icon(
                  Icons.support_agent,
                  color: AppThemeSystem.primaryColor,
                  size:
                      AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                          ? 32
                          : 36,
                ),
              ),
              SizedBox(width: AppThemeSystem.getElementSpacing(context)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'need_more_help'.tr(),
                      style: AppThemeSystem.getTextStyle(
                        context,
                        FontSizeType.h6,
                        color: AppThemeSystem.getPrimaryTextColor(context),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(
                        height: AppThemeSystem.getElementSpacing(context) / 4),
                    Text(
                      'support_team_available'.tr(),
                      style: AppThemeSystem.getTextStyle(
                        context,
                        FontSizeType.body2,
                        color: AppThemeSystem.getSecondaryTextColor(context),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                color: AppThemeSystem.getSecondaryTextColor(context),
                size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                    ? 20
                    : 24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
