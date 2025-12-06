import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class DeleteAccountWidget extends StatefulWidget {
  final Function(String selectedReason) onReasonSelected;

  const DeleteAccountWidget({
    super.key,
    required this.onReasonSelected,
  });

  @override
  State<DeleteAccountWidget> createState() => _DeleteAccountWidgetState();
}

class _DeleteAccountWidgetState extends State<DeleteAccountWidget> {
  String? selectedReason;
  final TextEditingController otherReasonController = TextEditingController();
  bool showOtherField = false;

  final List<Map<String, dynamic>> deleteReasons = [
    {
      'key': 'no_longer_needed',
      'title': 'Je n\'ai plus besoin de l\'application',
      'icon': Icons.not_interested,
    },
    {
      'key': 'privacy_concerns',
      'title': 'Préoccupations concernant la confidentialité',
      'icon': Icons.privacy_tip,
    },
    {
      'key': 'too_expensive',
      'title': 'Trop cher',
      'icon': Icons.money_off,
    },
    {
      'key': 'bad_experience',
      'title': 'Mauvaise expérience utilisateur',
      'icon': Icons.sentiment_dissatisfied,
    },
    {
      'key': 'technical_issues',
      'title': 'Problèmes techniques récurrents',
      'icon': Icons.bug_report,
    },
    {
      'key': 'switching_platform',
      'title': 'Passage à une autre plateforme',
      'icon': Icons.swap_horiz,
    },
    {
      'key': 'other',
      'title': 'Autre raison',
      'icon': Icons.edit_note,
    },
  ];

  @override
  void dispose() {
    otherReasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: AppThemeSystem.getHorizontalPadding(context),
        vertical: AppThemeSystem.getVerticalPadding(context),
      ),
      child: Container(
        padding: EdgeInsets.all(AppThemeSystem.getSectionSpacing(context)),
        decoration: BoxDecoration(
          color: AppThemeSystem.getSurfaceColor(context),
          borderRadius: BorderRadius.circular(
              AppThemeSystem.getBorderRadius(context, BorderRadiusType.large)),
          boxShadow: [
            BoxShadow(
              color: AppThemeSystem.blackColor.withValues(alpha: 0.1),
              blurRadius:
                  AppThemeSystem.getElevation(context, ElevationType.high),
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(
                      AppThemeSystem.getElementSpacing(context) / 1.5),
                  decoration: BoxDecoration(
                    color: AppThemeSystem.errorColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(
                        AppThemeSystem.getBorderRadius(
                            context, BorderRadiusType.medium)),
                  ),
                  child: Icon(
                    Icons.warning,
                    color: AppThemeSystem.errorColor,
                    size: AppThemeSystem.getDeviceType(context) ==
                            DeviceType.mobile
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
                        'Supprimer mon compte',
                        style: AppThemeSystem.getTextStyle(
                          context,
                          FontSizeType.h5,
                          color: AppThemeSystem.getPrimaryTextColor(context),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(
                          height:
                              AppThemeSystem.getElementSpacing(context) / 3),
                      Text(
                        'Pourquoi souhaitez-vous supprimer votre compte ?',
                        style: AppThemeSystem.getTextStyle(
                          context,
                          FontSizeType.caption,
                          color: AppThemeSystem.getSecondaryTextColor(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            SizedBox(height: AppThemeSystem.getElementSpacing(context)),

            // List of reasons
            Container(
              constraints: BoxConstraints(
                maxHeight: size.height * 0.35,
              ),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    ...deleteReasons.map((reason) => _buildReasonTile(reason)),

                    // Other reason text field
                    if (showOtherField) ...[
                      SizedBox(
                          height: AppThemeSystem.getElementSpacing(context)),
                      Container(
                        padding: EdgeInsets.all(
                            AppThemeSystem.getElementSpacing(context)),
                        decoration: BoxDecoration(
                          color: AppThemeSystem.getBackgroundColor(context),
                          borderRadius: BorderRadius.circular(
                              AppThemeSystem.getBorderRadius(
                                  context, BorderRadiusType.medium)),
                          border: Border.all(
                            color: AppThemeSystem.errorColor
                                .withValues(alpha: 0.2),
                          ),
                        ),
                        child: TextField(
                          controller: otherReasonController,
                          style: AppThemeSystem.getTextStyle(
                            context,
                            FontSizeType.body2,
                            color: AppThemeSystem.getPrimaryTextColor(context),
                          ),
                          maxLines: 3,
                          decoration: InputDecoration(
                            hintText: 'Décrivez votre raison...',
                            hintStyle: AppThemeSystem.getTextStyle(
                              context,
                              FontSizeType.body2,
                              color:
                                  AppThemeSystem.getSecondaryTextColor(context),
                            ),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                          ),
                          onChanged: (value) {
                            if (selectedReason == 'other') {
                              setState(() {});
                            }
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            SizedBox(height: AppThemeSystem.getElementSpacing(context)),

            // Action buttons
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Get.back(),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                          vertical: AppThemeSystem.getElementSpacing(context)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                            AppThemeSystem.getBorderRadius(
                                context, BorderRadiusType.medium)),
                      ),
                    ),
                    child: Text(
                      'Annuler',
                      style: AppThemeSystem.getTextStyle(
                        context,
                        FontSizeType.button,
                        color: AppThemeSystem.getSecondaryTextColor(context),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: AppThemeSystem.getElementSpacing(context)),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _canProceed() ? _handleContinue : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppThemeSystem.errorColor,
                      foregroundColor: AppThemeSystem.whiteColor,
                      padding: EdgeInsets.symmetric(
                          vertical: AppThemeSystem.getElementSpacing(context)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                            AppThemeSystem.getBorderRadius(
                                context, BorderRadiusType.medium)),
                      ),
                    ),
                    child: Text(
                      'Continuer',
                      style: AppThemeSystem.getTextStyle(
                        context,
                        FontSizeType.button,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReasonTile(Map<String, dynamic> reason) {
    final isSelected = selectedReason == reason['key'];

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedReason = reason['key'];
          showOtherField = reason['key'] == 'other';
          if (reason['key'] != 'other') {
            otherReasonController.clear();
          }
        });
      },
      child: Container(
        margin: EdgeInsets.only(
            bottom: AppThemeSystem.getElementSpacing(context) / 1.5),
        padding: EdgeInsets.all(AppThemeSystem.getElementSpacing(context)),
        decoration: BoxDecoration(
          color: isSelected
              ? AppThemeSystem.errorColor.withValues(alpha: 0.08)
              : AppThemeSystem.getBackgroundColor(context),
          borderRadius: BorderRadius.circular(
              AppThemeSystem.getBorderRadius(context, BorderRadiusType.medium)),
          border: Border.all(
            color: isSelected
                ? AppThemeSystem.errorColor.withValues(alpha: 0.3)
                : AppThemeSystem.getBorderColor(context),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(
                  AppThemeSystem.getElementSpacing(context) / 1.5),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppThemeSystem.errorColor.withValues(alpha: 0.15)
                    : AppThemeSystem.getSecondaryTextColor(context)
                        .withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(
                    AppThemeSystem.getBorderRadius(
                        context, BorderRadiusType.small)),
              ),
              child: Icon(
                reason['icon'],
                color: isSelected
                    ? AppThemeSystem.errorColor
                    : AppThemeSystem.getSecondaryTextColor(context),
                size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                    ? 20
                    : 24,
              ),
            ),
            SizedBox(width: AppThemeSystem.getElementSpacing(context)),
            Expanded(
              child: Text(
                reason['title'],
                style: AppThemeSystem.getTextStyle(
                  context,
                  FontSizeType.body2,
                  color: isSelected
                      ? AppThemeSystem.getPrimaryTextColor(context)
                      : AppThemeSystem.getSecondaryTextColor(context),
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: AppThemeSystem.errorColor,
                size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                    ? 20
                    : 24,
              ),
          ],
        ),
      ),
    );
  }

  bool _canProceed() {
    if (selectedReason == null) return false;
    if (selectedReason == 'other') {
      return otherReasonController.text.trim().isNotEmpty;
    }
    return true;
  }

  void _handleContinue() {
    String finalReason = selectedReason!;

    if (selectedReason == 'other') {
      finalReason = otherReasonController.text.trim();
    } else {
      // Get the title for predefined reasons
      final reason = deleteReasons.firstWhere(
        (r) => r['key'] == selectedReason,
        orElse: () => {'title': selectedReason},
      );
      finalReason = reason['title'];
    }

    Get.back();
    widget.onReasonSelected(finalReason);
  }
}
