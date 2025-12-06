// lib/app/widgets/subscription_card.dart
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/ngoma_subscription.dart';
import 'package:eachat/app/utils/format_utils.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class SubscriptionCard extends StatelessWidget {
  final Subscription subscription;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback? onRename;

  const SubscriptionCard({
    super.key,
    required this.subscription,
    this.isSelected = false,
    required this.onTap,
    this.onRename,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: EdgeInsets.symmetric(
          vertical: context.elementSpacing / 1.5,
          horizontal: context.elementSpacing / 3,
        ),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [
                    AppThemeSystem.primaryColor.withValues(alpha: 0.8),
                    AppThemeSystem.primaryColor.withValues(alpha: 0.6),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isSelected
              ? null
              : (Theme.of(context).brightness == Brightness.dark
                  ? AppThemeSystem.grey800
                  : AppThemeSystem.grey100),
          borderRadius: context.borderRadius(BorderRadiusType.large),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? AppThemeSystem.primaryColor.withValues(alpha: 0.4)
                  : Colors.black.withValues(alpha: 0.2),
              blurRadius: context.elevation(ElevationType.medium),
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(
            color:
                isSelected ? AppThemeSystem.primaryColor : context.borderColor,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context),
            if (subscription.isFreeTrial)
              _buildFreeTrialContent(context)
            else
              _buildPaidContent(context),
            _buildStorageSection(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        context.horizontalPadding,
        context.elementSpacing,
        context.horizontalPadding,
        context.elementSpacing / 1.5,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subscription.isFreeTrial
                      ? 'subscription_card.free_trial'.tr()
                      : subscription.label ??
                          subscription.package?.name ??
                          'subscription_card.subscription'.tr(),
                  style: context.h6.copyWith(
                    color: isSelected
                        ? AppThemeSystem.whiteColor
                        : context.primaryTextColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: context.elementSpacing / 3),
                if (subscription.label != null &&
                    subscription.label != subscription.package?.name)
                  Text(
                    subscription.package?.name ?? '',
                    style: context.caption.copyWith(
                      color: isSelected
                          ? AppThemeSystem.whiteColor.withValues(alpha: 0.6)
                          : context.secondaryTextColor,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                Text(
                  subscription.isFreeTrial
                      ? 'subscription_card.limited_features'.tr()
                      : subscription.package?.summary ?? '',
                  style: context.body2.copyWith(
                    color: isSelected
                        ? AppThemeSystem.whiteColor.withValues(alpha: 0.7)
                        : context.secondaryTextColor,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Row(
            children: [
              if (onRename != null && !subscription.isFreeTrial)
                IconButton(
                  onPressed: onRename,
                  icon: Icon(
                    Icons.edit,
                    color: isSelected
                        ? AppThemeSystem.whiteColor.withValues(alpha: 0.6)
                        : context.secondaryTextColor,
                    size: context.deviceType == DeviceType.mobile ? 18 : 22,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              _buildStatusBadge(context),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(BuildContext context) {
    Color backgroundColor;
    Color textColor;
    String text;
    IconData icon;

    if (subscription.isExpired) {
      backgroundColor = AppThemeSystem.errorColor.withValues(alpha: 0.2);
      textColor = AppThemeSystem.errorColor;
      text = 'subscription_card.expired'.tr();
      icon = Icons.timer_off_outlined;
    } else if (subscription.isFreezed) {
      backgroundColor = AppThemeSystem.infoColor.withValues(alpha: 0.2);
      textColor = AppThemeSystem.infoColor;
      text = 'subscription_card.frozen'.tr();
      icon = Icons.ac_unit;
    } else if (subscription.isFreeTrial) {
      backgroundColor = AppThemeSystem.successColor.withValues(alpha: 0.2);
      textColor = AppThemeSystem.successColor;
      text = 'subscription_card.free'.tr();
      icon = Icons.stars;
    } else {
      backgroundColor = AppThemeSystem.warningColor.withValues(alpha: 0.2);
      textColor = AppThemeSystem.warningColor;
      text = 'subscription_card.active'.tr();
      icon = Icons.check_circle_outline;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.elementSpacing / 1.5,
        vertical: context.elementSpacing / 3,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: context.borderRadius(BorderRadiusType.medium),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: textColor,
            size: context.deviceType == DeviceType.mobile ? 10 : 12,
          ),
          SizedBox(width: context.elementSpacing / 3),
          Text(
            text,
            style: context.caption.copyWith(
              color: textColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFreeTrialContent(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.horizontalPadding,
        context.elementSpacing / 1.5,
        context.horizontalPadding,
        context.elementSpacing,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${subscription.productsCount} ${'subscription_card.products'.tr()}',
                style: context.body2.copyWith(
                  color: isSelected
                      ? AppThemeSystem.whiteColor
                      : context.primaryTextColor,
                ),
              ),
              Text(
                'subscription_card.created_on'.tr(namedArgs: {
                  'date': FormatUtils.formatDate(subscription.createdAt)
                }),
                style: context.body2.copyWith(
                  color: isSelected
                      ? AppThemeSystem.whiteColor.withValues(alpha: 0.6)
                      : context.secondaryTextColor,
                ),
              ),
            ],
          ),
          SizedBox(height: context.elementSpacing / 1.5),
          Text(
            'subscription_card.free_trial_description'.tr(),
            style: context.body2.copyWith(
              color: isSelected
                  ? AppThemeSystem.whiteColor.withValues(alpha: 0.6)
                  : context.secondaryTextColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaidContent(BuildContext context) {
    final package = subscription.package;
    if (package == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.horizontalPadding,
        context.elementSpacing / 1.5,
        context.horizontalPadding,
        context.elementSpacing,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${FormatUtils.formatPrice(package.price)} FCFA',
                style: context.h6.copyWith(
                  color: isSelected
                      ? AppThemeSystem.whiteColor
                      : context.primaryTextColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (subscription.expiredDate != null)
                Text(
                  'subscription_card.expires_on'.tr(namedArgs: {
                    'date': FormatUtils.formatDate(subscription.expiredDate!)
                  }),
                  style: context.body2.copyWith(
                    color: isSelected
                        ? AppThemeSystem.whiteColor.withValues(alpha: 0.6)
                        : context.secondaryTextColor,
                  ),
                ),
            ],
          ),
          SizedBox(height: context.elementSpacing / 1.5),
          Text(
            '${subscription.productsCount} ${'subscription_card.products'.tr()} - ${package.nbrDay} ${'subscription_card.days'.tr()}',
            style: context.body2.copyWith(
              color: isSelected
                  ? AppThemeSystem.whiteColor.withValues(alpha: 0.7)
                  : context.secondaryTextColor,
            ),
          ),
          if (package.isPremium)
            Container(
              margin: EdgeInsets.only(top: context.elementSpacing / 1.5),
              padding: EdgeInsets.symmetric(
                horizontal: context.elementSpacing / 1.5,
                vertical: context.elementSpacing / 3,
              ),
              decoration: BoxDecoration(
                color: AppThemeSystem.warningColor.withValues(alpha: 0.2),
                borderRadius: context.borderRadius(BorderRadiusType.medium),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.star,
                    color: AppThemeSystem.warningColor,
                    size: context.deviceType == DeviceType.mobile ? 12 : 16,
                  ),
                  SizedBox(width: context.elementSpacing / 3),
                  Text(
                    'subscription_card.premium'.tr(),
                    style: context.body2.copyWith(
                      color: AppThemeSystem.warningColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStorageSection(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(context.horizontalPadding),
      decoration: BoxDecoration(
        color: Colors.black12,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(
              AppThemeSystem.getBorderRadius(context, BorderRadiusType.large)),
          bottomRight: Radius.circular(
              AppThemeSystem.getBorderRadius(context, BorderRadiusType.large)),
        ),
        border: Border(
          top: BorderSide(
            color: isSelected
                ? AppThemeSystem.whiteColor.withValues(alpha: 0.24)
                : context.borderColor,
            width: 1,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'subscription_card.storage'.tr(),
                style: context.body2.copyWith(
                  color: isSelected
                      ? AppThemeSystem.whiteColor.withValues(alpha: 0.7)
                      : context.secondaryTextColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (subscription.isStorageLocked)
                Icon(
                  Icons.lock_outline,
                  color: isSelected
                      ? AppThemeSystem.whiteColor.withValues(alpha: 0.6)
                      : context.secondaryTextColor,
                  size: context.deviceType == DeviceType.mobile ? 14 : 18,
                ),
            ],
          ),
          SizedBox(height: context.elementSpacing / 1.5),
          Stack(
            children: [
              Container(
                height: context.deviceType == DeviceType.mobile ? 6 : 8,
                decoration: BoxDecoration(
                  color: AppThemeSystem.grey800,
                  borderRadius: context.borderRadius(BorderRadiusType.small),
                ),
              ),
              if (!subscription.isStorageLocked)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  height: context.deviceType == DeviceType.mobile ? 6 : 8,
                  width: subscription.storagePercentage.clamp(0, 100) * 2.0,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppThemeSystem.primaryColor,
                        AppThemeSystem.warningColor,
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: context.borderRadius(BorderRadiusType.small),
                  ),
                ),
              if (subscription.isStorageLocked)
                Container(
                  height: context.deviceType == DeviceType.mobile ? 6 : 8,
                  decoration: BoxDecoration(
                    borderRadius: context.borderRadius(BorderRadiusType.small),
                    color: AppThemeSystem.grey700,
                    backgroundBlendMode: BlendMode.overlay,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(
                      10,
                      (index) => Container(
                        width: 8,
                        height: 8,
                        color: AppThemeSystem.grey600.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: context.elementSpacing / 1.5),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                subscription.isStorageLocked
                    ? 'subscription_card.locked'.tr()
                    : FormatUtils.formatStorageSize(subscription.storageUsed),
                style: context.body2.copyWith(
                  color: isSelected
                      ? AppThemeSystem.whiteColor.withValues(alpha: 0.6)
                      : context.secondaryTextColor,
                ),
              ),
              if (!subscription.isStorageLocked)
                Text(
                  FormatUtils.formatStorageSize(subscription.storageAvailable),
                  style: context.body2.copyWith(
                    color: isSelected
                        ? AppThemeSystem.whiteColor.withValues(alpha: 0.6)
                        : context.secondaryTextColor,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
