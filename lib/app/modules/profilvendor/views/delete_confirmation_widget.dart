import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class DeleteConfirmationWidget extends StatefulWidget {
  final String reason;
  final Function() onConfirmDelete;
  final bool isDeleting;

  const DeleteConfirmationWidget({
    super.key,
    required this.reason,
    required this.onConfirmDelete,
    this.isDeleting = false,
  });

  @override
  State<DeleteConfirmationWidget> createState() =>
      _DeleteConfirmationWidgetState();
}

class _DeleteConfirmationWidgetState extends State<DeleteConfirmationWidget> {
  bool hasReadWarning = false;
  int warningReadTime = 0;
  bool canDelete = false;

  @override
  void initState() {
    super.initState();
    _startWarningTimer();
  }

  void _startWarningTimer() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) {
        setState(() {
          warningReadTime++;
          if (warningReadTime >= 8) {
            canDelete = true;
          }
        });
        return warningReadTime < 8;
      }
      return false;
    });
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
          constraints: BoxConstraints(
            maxHeight: size.height * 0.8,
          ),
          padding: EdgeInsets.all(AppThemeSystem.getSectionSpacing(context)),
          decoration: BoxDecoration(
            color: AppThemeSystem.getSurfaceColor(context),
            borderRadius: BorderRadius.circular(AppThemeSystem.getBorderRadius(
                context, BorderRadiusType.large)),
            border: Border.all(
                color: AppThemeSystem.errorColor.withValues(alpha: 0.5),
                width: 2),
            boxShadow: [
              BoxShadow(
                color: AppThemeSystem.blackColor.withValues(alpha: 0.3),
                blurRadius:
                    AppThemeSystem.getElevation(context, ElevationType.high),
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header with danger icon
                Container(
                  padding: EdgeInsets.all(
                      AppThemeSystem.getElementSpacing(context) * 1.5),
                  decoration: BoxDecoration(
                    color: AppThemeSystem.errorColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color:
                            AppThemeSystem.errorColor.withValues(alpha: 0.3)),
                  ),
                  child: Icon(
                    Icons.dangerous,
                    color: AppThemeSystem.errorColor,
                    size: AppThemeSystem.getDeviceType(context) ==
                            DeviceType.mobile
                        ? 48
                        : 56,
                  ),
                ),

                SizedBox(height: AppThemeSystem.getSectionSpacing(context)),

                // Warning title
                Text(
                  'ATTENTION - ACTION IRRÉVERSIBLE',
                  style: AppThemeSystem.getTextStyle(
                    context,
                    FontSizeType.h5,
                    color: AppThemeSystem.errorColor,
                    fontWeight: FontWeight.bold,
                  ).copyWith(letterSpacing: 0.5),
                  textAlign: TextAlign.center,
                ),

                SizedBox(height: AppThemeSystem.getElementSpacing(context)),

                // Reason display
                Container(
                  width: double.infinity,
                  padding:
                      EdgeInsets.all(AppThemeSystem.getElementSpacing(context)),
                  decoration: BoxDecoration(
                    color: AppThemeSystem.getBackgroundColor(context),
                    borderRadius: BorderRadius.circular(
                        AppThemeSystem.getBorderRadius(
                            context, BorderRadiusType.medium)),
                    border: Border.all(
                        color: AppThemeSystem.getBorderColor(context)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Raison sélectionnée :',
                        style: AppThemeSystem.getTextStyle(
                          context,
                          FontSizeType.caption,
                          color: AppThemeSystem.getSecondaryTextColor(context),
                        ),
                      ),
                      SizedBox(
                          height:
                              AppThemeSystem.getElementSpacing(context) / 3),
                      Text(
                        widget.reason,
                        style: AppThemeSystem.getTextStyle(
                          context,
                          FontSizeType.body2,
                          color: AppThemeSystem.getPrimaryTextColor(context),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(
                    height: AppThemeSystem.getElementSpacing(context) * 1.5),

                // Warning content
                Container(
                  constraints: BoxConstraints(
                    maxHeight: size.height * 0.25,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        _buildWarningItem(
                          'Suppression définitive de votre compte',
                          'Toutes vos données personnelles seront supprimées',
                          Icons.person_remove,
                        ),
                        _buildWarningItem(
                          'Tous vos produits supprimés',
                          'Articles, images et descriptions',
                          Icons.inventory_2,
                        ),
                        _buildWarningItem(
                          'Données commerciales effacées',
                          'Transactions, abonnements, revenus',
                          Icons.payment,
                        ),
                        _buildWarningItem(
                          'Contenu social perdu',
                          'Commentaires, notes, liste de souhaits',
                          Icons.favorite,
                        ),
                        _buildWarningItem(
                          'Fichiers système supprimés',
                          'Aucune récupération possible',
                          Icons.folder_delete,
                        ),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: AppThemeSystem.getElementSpacing(context)),

                // Timer warning
                if (!canDelete)
                  Container(
                    padding: EdgeInsets.all(
                        AppThemeSystem.getElementSpacing(context)),
                    decoration: BoxDecoration(
                      color: AppThemeSystem.warningColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(
                          AppThemeSystem.getBorderRadius(
                              context, BorderRadiusType.small)),
                      border: Border.all(
                          color: AppThemeSystem.warningColor
                              .withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.timer,
                            color: AppThemeSystem.warningColor,
                            size: AppThemeSystem.getDeviceType(context) ==
                                    DeviceType.mobile
                                ? 20
                                : 24),
                        SizedBox(
                            width:
                                AppThemeSystem.getElementSpacing(context) / 2),
                        Expanded(
                          child: Text(
                            'Veuillez lire attentivement (${8 - warningReadTime}s)',
                            style: AppThemeSystem.getTextStyle(
                              context,
                              FontSizeType.body2,
                              color: AppThemeSystem.warningColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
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
                              vertical:
                                  AppThemeSystem.getElementSpacing(context)),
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
                            color:
                                AppThemeSystem.getSecondaryTextColor(context),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: AppThemeSystem.getElementSpacing(context)),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: (!canDelete || widget.isDeleting)
                            ? null
                            : widget.onConfirmDelete,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppThemeSystem.errorColor,
                          foregroundColor: AppThemeSystem.whiteColor,
                          padding: EdgeInsets.symmetric(
                              vertical:
                                  AppThemeSystem.getElementSpacing(context)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                                AppThemeSystem.getBorderRadius(
                                    context, BorderRadiusType.medium)),
                          ),
                        ),
                        child: widget.isDeleting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                              )
                            : Text(
                                'SUPPRIMER DÉFINITIVEMENT',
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
        ));
  }

  Widget _buildWarningItem(String title, String description, IconData icon) {
    return Container(
      margin:
          EdgeInsets.only(bottom: AppThemeSystem.getElementSpacing(context)),
      padding: EdgeInsets.all(AppThemeSystem.getElementSpacing(context)),
      decoration: BoxDecoration(
        color: AppThemeSystem.errorColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(
            AppThemeSystem.getBorderRadius(context, BorderRadiusType.medium)),
        border:
            Border.all(color: AppThemeSystem.errorColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: AppThemeSystem.errorColor,
            size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                ? 20
                : 24,
          ),
          SizedBox(width: AppThemeSystem.getElementSpacing(context)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppThemeSystem.getTextStyle(
                    context,
                    FontSizeType.body2,
                    color: AppThemeSystem.getPrimaryTextColor(context),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: AppThemeSystem.getElementSpacing(context) / 4),
                Text(
                  description,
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
    );
  }
}
