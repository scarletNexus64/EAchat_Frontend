import 'package:flutter/material.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/modules/register/controllers/register_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class PasswordStrengthBar extends StatelessWidget {
  final RegisterController controller;

  const PasswordStrengthBar({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'password.strength'.tr(),
              style: context.body2.copyWith(
                color: context.secondaryTextColor,
              ),
            ),
            Obx(() => Text(
                  controller.passwordStrengthLevel.value,
                  style: context.body2.copyWith(
                    color: _getStrengthColor(controller.passwordStrength.value),
                    fontWeight: FontWeight.bold,
                  ),
                )),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 6,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            color: context.borderColor,
          ),
          child: Obx(() => FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: controller.passwordStrength.value / 100,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    gradient: LinearGradient(
                      colors: [
                        _getStrengthColor(controller.passwordStrength.value)
                            .withValues(alpha: 0.7),
                        _getStrengthColor(controller.passwordStrength.value),
                      ],
                    ),
                  ),
                ),
              )),
        ),
        const SizedBox(height: 4),
        Obx(() => AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: controller.passwordStrength.value > 0 ? 1.0 : 0.0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(
                  4,
                  (index) => Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: controller.passwordStrength.value >=
                              (index + 1) * 25
                          ? _getStrengthColor(controller.passwordStrength.value)
                          : context.borderColor,
                    ),
                  ),
                ),
              ),
            )),
      ],
    );
  }

  Color _getStrengthColor(int strength) {
    if (strength < 40) {
      return Colors.red.shade400;
    } else if (strength < 70) {
      return Colors.orange.shade400;
    } else if (strength < 90) {
      return Colors.lime.shade400;
    } else {
      return Colors.green.shade400;
    }
  }
}
