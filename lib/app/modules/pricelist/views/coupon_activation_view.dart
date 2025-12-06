import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import '../controllers/pricelist_controller.dart';

class CouponActivationView extends GetView<PricelistController> {
  final String packageType;
  final String packageName;
  final IconData packageIcon;
  final Color packageColor;

  const CouponActivationView({
    super.key,
    required this.packageType,
    required this.packageName,
    required this.packageIcon,
    required this.packageColor,
  });

  @override
  Widget build(BuildContext context) {
    final TextEditingController couponController = TextEditingController();
    final RxBool isLoading = false.obs;
    final RxString errorMessage = ''.obs;

    return Scaffold(
      backgroundColor: AppThemeSystem.getBackgroundColor(context),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: AppThemeSystem.getSurfaceColor(context),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back,
              color: AppThemeSystem.getPrimaryTextColor(context)),
          onPressed: () => Get.back(),
        ),
        title: Text(
          tr('coupon.activate_service'),
          style: AppThemeSystem.getTextStyle(
            context,
            FontSizeType.h5,
            color: AppThemeSystem.getPrimaryTextColor(context),
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(AppThemeSystem.getHorizontalPadding(context)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: AppThemeSystem.getSectionSpacing(context)),
            _buildServiceHeader(context),
            SizedBox(height: AppThemeSystem.getSectionSpacing(context) * 1.5),
            _buildCouponSection(context, couponController, errorMessage),
            SizedBox(height: AppThemeSystem.getSectionSpacing(context)),
            _buildActivationButton(
                context, couponController, isLoading, errorMessage),
            SizedBox(height: AppThemeSystem.getSectionSpacing(context) * 2),
            _buildInfoSection(context),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceHeader(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppThemeSystem.getSectionSpacing(context)),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            packageColor.withValues(alpha: 0.1),
            packageColor.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(
            AppThemeSystem.getBorderRadius(context, BorderRadiusType.large)),
        border: Border.all(
          color: packageColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(AppThemeSystem.getElementSpacing(context)),
            decoration: BoxDecoration(
              color: packageColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(
                  AppThemeSystem.getBorderRadius(
                      context, BorderRadiusType.medium)),
              border: Border.all(
                  color: packageColor.withValues(alpha: 0.4), width: 1.5),
            ),
            child: Icon(
              packageIcon,
              color: packageColor,
              size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                  ? 36
                  : 42,
            ),
          ),
          SizedBox(height: AppThemeSystem.getElementSpacing(context)),
          Text(
            packageName,
            style: AppThemeSystem.getTextStyle(
              context,
              FontSizeType.h4,
              fontWeight: FontWeight.bold,
              color: AppThemeSystem.getPrimaryTextColor(context),
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppThemeSystem.getElementSpacing(context) / 2),
          Text(
            tr('coupon.service_locked'),
            style: AppThemeSystem.getTextStyle(
              context,
              FontSizeType.body2,
              color: AppThemeSystem.getSecondaryTextColor(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCouponSection(BuildContext context,
      TextEditingController controller, RxString errorMessage) {
    return Container(
      padding: EdgeInsets.all(AppThemeSystem.getSectionSpacing(context)),
      decoration: BoxDecoration(
        color: AppThemeSystem.getSurfaceColor(context),
        borderRadius: BorderRadius.circular(
            AppThemeSystem.getBorderRadius(context, BorderRadiusType.large)),
        border: Border.all(
          color: AppThemeSystem.getBorderColor(context),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.confirmation_number_outlined,
                color: AppThemeSystem.primaryColor,
                size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                    ? 20
                    : 24,
              ),
              SizedBox(width: AppThemeSystem.getElementSpacing(context)),
              Text(
                tr('coupon.enter_code'),
                style: AppThemeSystem.getTextStyle(
                  context,
                  FontSizeType.subtitle1,
                  fontWeight: FontWeight.bold,
                  color: AppThemeSystem.getPrimaryTextColor(context),
                ),
              ),
            ],
          ),
          SizedBox(height: AppThemeSystem.getElementSpacing(context)),
          Text(
            tr('coupon.enter_code_description'),
            style: AppThemeSystem.getTextStyle(
              context,
              FontSizeType.body2,
              color: AppThemeSystem.getSecondaryTextColor(context),
            ),
          ),
          SizedBox(height: AppThemeSystem.getElementSpacing(context) * 1.5),
          TextField(
            controller: controller,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[A-Z0-9-]')),
              LengthLimitingTextInputFormatter(20),
            ],
            style: AppThemeSystem.getTextStyle(
              context,
              FontSizeType.h5,
              color: AppThemeSystem.getPrimaryTextColor(context),
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              hintText: 'XXXX-XXXX-XXXX',
              hintStyle: AppThemeSystem.getTextStyle(
                context,
                FontSizeType.h5,
                color: AppThemeSystem.getSecondaryTextColor(context)
                    .withValues(alpha: 0.5),
              ),
              filled: true,
              fillColor: AppThemeSystem.getBackgroundColor(context),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(
                    AppThemeSystem.getBorderRadius(
                        context, BorderRadiusType.medium)),
                borderSide: BorderSide(
                  color: AppThemeSystem.getBorderColor(context),
                  width: 1,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(
                    AppThemeSystem.getBorderRadius(
                        context, BorderRadiusType.medium)),
                borderSide: BorderSide(
                  color: AppThemeSystem.getBorderColor(context),
                  width: 1,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(
                    AppThemeSystem.getBorderRadius(
                        context, BorderRadiusType.medium)),
                borderSide: BorderSide(
                  color: AppThemeSystem.primaryColor,
                  width: 2,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(
                    AppThemeSystem.getBorderRadius(
                        context, BorderRadiusType.medium)),
                borderSide: BorderSide(
                  color: AppThemeSystem.errorColor,
                  width: 2,
                ),
              ),
              contentPadding: EdgeInsets.symmetric(
                vertical: AppThemeSystem.getElementSpacing(context) * 1.5,
                horizontal: AppThemeSystem.getElementSpacing(context),
              ),
            ),
          ),
          Obx(() {
            if (errorMessage.value.isNotEmpty) {
              return Padding(
                padding: EdgeInsets.only(
                    top: AppThemeSystem.getElementSpacing(context)),
                child: Text(
                  errorMessage.value,
                  style: AppThemeSystem.getTextStyle(
                    context,
                    FontSizeType.caption,
                    color: AppThemeSystem.errorColor,
                  ),
                ),
              );
            }
            return const SizedBox.shrink();
          }),
        ],
      ),
    );
  }

  Widget _buildActivationButton(
      BuildContext context,
      TextEditingController controller,
      RxBool isLoading,
      RxString errorMessage) {
    return Obx(() => ElevatedButton(
          onPressed: isLoading.value
              ? null
              : () async {
                  final code = controller.text.trim();
                  if (code.isEmpty) {
                    errorMessage.value = tr('coupon.error_empty');
                    return;
                  }

                  errorMessage.value = '';
                  isLoading.value = true;

                  try {
                    await Get.find<PricelistController>()
                        .activateCoupon(code, packageType);

                    Get.back();
                    Get.snackbar(
                      tr('success'),
                      tr('coupon.activation_success'),
                      backgroundColor: AppThemeSystem.successColor,
                      colorText: AppThemeSystem.whiteColor,
                      snackPosition: SnackPosition.BOTTOM,
                    );
                  } catch (e) {
                    errorMessage.value = tr('coupon.error_invalid');
                  } finally {
                    isLoading.value = false;
                  }
                },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppThemeSystem.primaryColor,
            padding: EdgeInsets.symmetric(
              vertical: AppThemeSystem.getElementSpacing(context) * 1.5,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(
                  AppThemeSystem.getBorderRadius(
                      context, BorderRadiusType.medium)),
            ),
            elevation:
                AppThemeSystem.getElevation(context, ElevationType.medium),
          ),
          child: isLoading.value
              ? SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    color: AppThemeSystem.whiteColor,
                    strokeWidth: 2,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.lock_open,
                      color: AppThemeSystem.whiteColor,
                      size: AppThemeSystem.getDeviceType(context) ==
                              DeviceType.mobile
                          ? 20
                          : 24,
                    ),
                    SizedBox(width: AppThemeSystem.getElementSpacing(context)),
                    Text(
                      tr('coupon.activate_button'),
                      style: AppThemeSystem.getTextStyle(
                        context,
                        FontSizeType.button,
                        color: AppThemeSystem.whiteColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
        ));
  }

  Widget _buildInfoSection(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppThemeSystem.getSectionSpacing(context)),
      decoration: BoxDecoration(
        color: AppThemeSystem.infoColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(
            AppThemeSystem.getBorderRadius(context, BorderRadiusType.medium)),
        border: Border.all(
          color: AppThemeSystem.infoColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                color: AppThemeSystem.infoColor,
                size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                    ? 18
                    : 20,
              ),
              SizedBox(width: AppThemeSystem.getElementSpacing(context)),
              Expanded(
                child: Text(
                  tr('coupon.how_to_get'),
                  style: AppThemeSystem.getTextStyle(
                    context,
                    FontSizeType.subtitle2,
                    fontWeight: FontWeight.bold,
                    color: AppThemeSystem.infoColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: AppThemeSystem.getElementSpacing(context)),
          Text(
            tr('coupon.how_to_get_description'),
            style: AppThemeSystem.getTextStyle(
              context,
              FontSizeType.body2,
              color: AppThemeSystem.getPrimaryTextColor(context),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
