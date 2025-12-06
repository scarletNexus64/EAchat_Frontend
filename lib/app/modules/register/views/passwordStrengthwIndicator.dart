import 'package:flutter/material.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/modules/register/controllers/register_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class PasswordStrengthIndicator extends StatelessWidget {
  final RegisterController controller;

  const PasswordStrengthIndicator({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(context.elementSpacing),
      decoration: BoxDecoration(
        color: context.surfaceColor.withValues(alpha: 0.8),
        borderRadius: context.borderRadius(BorderRadiusType.medium),
        border: Border.all(
          color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'password.password_requirements'.tr(),
            style: context.body2.copyWith(
              color: context.secondaryTextColor,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: context.elementSpacing * 0.75),
          Obx(() => _buildRequirement(
                context,
                'password.at_least_6_chars'.tr(),
                controller.hasMinLength.value,
              )),
          SizedBox(height: context.elementSpacing * 0.5),
          Obx(() => _buildRequirement(
                context,
                'password.at_least_1_uppercase'.tr(),
                controller.hasUpperCase.value,
              )),
          SizedBox(height: context.elementSpacing * 0.5),
          Obx(() => _buildRequirement(
                context,
                'password.at_least_1_digit'.tr(),
                controller.hasNumber.value,
              )),
          SizedBox(height: context.elementSpacing * 0.5),
          Obx(() => _buildRequirement(
                context,
                'password.at_least_1_special'.tr(),
                controller.hasSpecialChar.value,
              )),
        ],
      ),
    );
  }

  Widget _buildRequirement(BuildContext context, String text, bool isMet) {
    return Row(
      children: [
        Icon(
          isMet ? Icons.check_circle : Icons.circle_outlined,
          color:
              isMet ? AppThemeSystem.primaryColor : context.secondaryTextColor,
          size: 20,
        ),
        SizedBox(width: context.elementSpacing * 0.5),
        Text(
          text,
          style: context.caption.copyWith(
            color: isMet
                ? AppThemeSystem.primaryColor
                : context.secondaryTextColor,
            fontWeight: isMet ? FontWeight.w500 : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}
