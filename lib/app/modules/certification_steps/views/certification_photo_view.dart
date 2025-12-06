import 'dart:io';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:image_picker/image_picker.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/utils/image_crop_page.dart';
import 'package:eachat/app/data/services/cni_verification_service.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/data/models/ngoma_package.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';
import 'package:eachat/app/modules/pricelist/controllers/pricelist_controller.dart';
import 'dart:io' as io;

class CertificationPhotoView extends StatefulWidget {
  const CertificationPhotoView({super.key});

  @override
  State<CertificationPhotoView> createState() => _CertificationPhotoViewState();
}

class _CertificationPhotoViewState extends State<CertificationPhotoView> {
  final ImagePicker _picker = ImagePicker();
  final CNIVerificationService _cniService = Get.find<CNIVerificationService>();

  File? _photoFile;
  bool _isLoading = false;

  Future<void> _selectImage() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );

      if (pickedFile != null) {
        final croppedFile = await Get.to<File>(
          () => ImageCropPage(
            imagePath: pickedFile.path,
            aspectRatio: 1.0, // Ratio carré pour les photos de profil
            showEditOptions: false,
          ),
        );

        if (croppedFile != null) {
          setState(() {
            _photoFile = croppedFile;
          });
        }
      }
    } catch (e) {
      Get.snackbar(
        'error'.tr(),
        'certification_photo.image_selection_error'.tr(),
        backgroundColor: AppThemeSystem.errorColor,
        colorText: AppThemeSystem.whiteColor,
      );
    }
  }

  Future<void> _takePhoto() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
      );

      if (photo != null) {
        final croppedFile = await Get.to<File>(
          () => ImageCropPage(
            imagePath: photo.path,
            aspectRatio: 1.0, // Ratio carré pour les photos de profil
            showEditOptions: false,
          ),
        );

        if (croppedFile != null) {
          setState(() {
            _photoFile = croppedFile;
          });
        }
      }
    } catch (e) {
      Get.snackbar(
        'error'.tr(),
        'certification_photo.take_photo_error'.tr(),
        backgroundColor: AppThemeSystem.errorColor,
        colorText: AppThemeSystem.whiteColor,
      );
    }
  }

  void _showImageSourceOptions() {
    Get.bottomSheet(
      Container(
        padding: EdgeInsets.all(AppThemeSystem.getVerticalPadding(context)),
        decoration: BoxDecoration(
          color: AppThemeSystem.getSurfaceColor(context),
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppThemeSystem.getBorderRadius(
                  context, BorderRadiusType.large))),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'certification_photo.choose_source'.tr(),
              style: AppThemeSystem.getTextStyle(
                context,
                FontSizeType.h5,
                fontWeight: FontWeight.bold,
                color: AppThemeSystem.getPrimaryTextColor(context),
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading:
                  Icon(Icons.photo_library, color: AppThemeSystem.infoColor),
              title: Text('certification_photo.gallery'.tr(),
                  style: AppThemeSystem.getTextStyle(
                      context, FontSizeType.body1,
                      color: AppThemeSystem.getPrimaryTextColor(context))),
              onTap: () {
                Get.back();
                _selectImage();
              },
            ),
            ListTile(
              leading:
                  Icon(Icons.camera_alt, color: AppThemeSystem.successColor),
              title: Text('certification_photo.camera'.tr(),
                  style: AppThemeSystem.getTextStyle(
                      context, FontSizeType.body1,
                      color: AppThemeSystem.getPrimaryTextColor(context))),
              onTap: () {
                Get.back();
                _takePhoto();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitPhoto() async {
    if (_photoFile == null) {
      Get.snackbar(
        'warning'.tr(),
        'certification_photo.take_photo_warning'.tr(),
        backgroundColor: AppThemeSystem.warningColor,
        colorText: AppThemeSystem.whiteColor,
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Utiliser le service existant avec recto: false pour indiquer que c'est une photo de profil
      final result = await _cniService.uploadDocuments(
        documentType: 'selfie',
        rectoPath: _photoFile!.path,
        versoPath: null,
      );

      if (result['success']) {
        Get.snackbar(
          'success'.tr(),
          'certification_photo.photo_submitted_successfully'.tr(),
          backgroundColor: AppThemeSystem.successColor,
          colorText: AppThemeSystem.whiteColor,
        );

        // Récupérer les données du package et aller au paiement
        final packageData = Get.find<AppLifecycleService>()
            .getState('certification_package_data');
        if (packageData != null) {
          final package = Package.fromJson(packageData);

          // Sur iOS, déclencher directement l'achat StoreKit
          if (io.Platform.isIOS) {
            print(
                '📱 CertificationPhoto: iOS detected, triggering StoreKit purchase');
            final pricelistController = Get.find<PricelistController>();

            // Trouver le produit StoreKit correspondant
            String storeKitProductId = 'CERTIFICATION_CLASSIC'; // Default
            if (package.name.toLowerCase().contains('vip')) {
              storeKitProductId = 'CERTIFICATION_VIP';
            } else if (package.name.toLowerCase().contains('classic')) {
              storeKitProductId = 'CERTIFICATION_CLASSIC';
            }

            print(
                '🛒 CertificationPhoto: Looking for StoreKit product: $storeKitProductId');

            // Charger les produits et trouver le bon
            await pricelistController.loadUserProducts();
            final storeKitProduct =
                pricelistController.storeKitProducts.firstWhereOrNull(
              (product) => product['productID'] == storeKitProductId,
            );

            if (storeKitProduct != null) {
              print(
                  '✅ CertificationPhoto: Found StoreKit product, triggering direct purchase');
              // Bypasser onStoreKitProductSelected qui redirige vers documents
              // et appeler directement l'achat puisque les documents sont déjà uploadés
              await pricelistController
                  .startIosPurchaseWithProduct(storeKitProduct);
            } else {
              print(
                  '❌ CertificationPhoto: StoreKit product not found, falling back to Android flow');
              Get.offNamed(Routes.SOUSCRIBTION, arguments: package);
            }
          } else {
            // Sur Android, aller vers la page de paiement normale
            Get.offNamed(Routes.SOUSCRIBTION, arguments: package);
          }
        } else {
          Get.back();
        }
      } else {
        Get.snackbar(
          'error'.tr(),
          result['message'] ?? 'certification_photo.submission_error'.tr(),
          backgroundColor: AppThemeSystem.errorColor,
          colorText: AppThemeSystem.whiteColor,
        );
      }
    } catch (e) {
      Get.snackbar(
        'error'.tr(),
        'certification_photo.error_occurred'.tr(args: [e.toString()]),
        backgroundColor: AppThemeSystem.errorColor,
        colorText: AppThemeSystem.whiteColor,
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppThemeSystem.getBackgroundColor(context),
      appBar: AppBar(
        backgroundColor: AppThemeSystem.getSurfaceColor(context),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back,
              color: AppThemeSystem.getPrimaryTextColor(context)),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'certification_photo.photo_verification'.tr(),
          style: AppThemeSystem.getTextStyle(
            context,
            FontSizeType.h6,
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
            // En-tête avec illustration
            _buildHeader(),

            SizedBox(height: AppThemeSystem.getElementSpacing(context)),

            // Instructions importantes
            _buildInstructions(),

            SizedBox(height: AppThemeSystem.getSectionSpacing(context)),

            // Zone de photo
            _buildPhotoSection(),

            SizedBox(height: AppThemeSystem.getSectionSpacing(context)),

            // Bouton de soumission
            _buildSubmitButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        // Illustration
        Container(
          height: 200,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                AppThemeSystem.primaryColor.withValues(alpha: 0.05),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: Image.asset(
              'assets/images/illustration-rbg.png',
              errorBuilder: (context, error, stackTrace) {
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.person_pin_circle,
                      size: 80,
                      color: AppThemeSystem.primaryColor,
                    ),
                    SizedBox(height: AppThemeSystem.getElementSpacing(context)),
                    Icon(
                      Icons.credit_card,
                      size: 40,
                      color: AppThemeSystem.primaryColor.withValues(alpha: 0.7),
                    ),
                  ],
                );
              },
            ),
          ),
        ),

        SizedBox(height: AppThemeSystem.getSectionSpacing(context)),

        // Titre et description
        Text(
          'certification_photo.selfie_with_id'.tr(),
          style: AppThemeSystem.getTextStyle(
            context,
            FontSizeType.h3,
            fontWeight: FontWeight.bold,
            color: AppThemeSystem.getPrimaryTextColor(context),
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildPhotoSection() {
    return Container(
      height: 300,
      decoration: BoxDecoration(
        color: AppThemeSystem.getSurfaceColor(context),
        borderRadius: BorderRadius.circular(
            AppThemeSystem.getBorderRadius(context, BorderRadiusType.medium)),
        border: Border.all(
          color: AppThemeSystem.getBorderColor(context),
          width: 2,
          style: BorderStyle.solid,
        ),
      ),
      child: _photoFile != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(
                  AppThemeSystem.getBorderRadius(
                          context, BorderRadiusType.medium) -
                      2),
              child: Image.file(
                _photoFile!,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
              ),
            )
          : _buildPhotoPlaceholder(),
    );
  }

  Widget _buildPhotoPlaceholder() {
    return InkWell(
      onTap: _showImageSourceOptions,
      borderRadius: BorderRadius.circular(
          AppThemeSystem.getBorderRadius(context, BorderRadiusType.medium)),
      child: SizedBox(
        width: double.infinity,
        height: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Utiliser le placeholder ou une icône
            Image.asset(
              'assets/images/person.png',
              width: 80,
              height: 80,
              color: AppThemeSystem.grey600,
              errorBuilder: (context, error, stackTrace) {
                return Icon(
                  Icons.person_add_alt_1,
                  size: 80,
                  color: AppThemeSystem.grey600,
                );
              },
            ),
            SizedBox(height: AppThemeSystem.getElementSpacing(context)),
            Text(
              'certification_photo.tap_to_add_photo'.tr(),
              style: AppThemeSystem.getTextStyle(
                context,
                FontSizeType.body1,
                color: AppThemeSystem.grey600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructions() {
    return Container(
      padding: EdgeInsets.all(AppThemeSystem.getVerticalPadding(context)),
      decoration: BoxDecoration(
        color: AppThemeSystem.getSurfaceColor(context),
        borderRadius: BorderRadius.circular(
            AppThemeSystem.getBorderRadius(context, BorderRadiusType.medium)),
        border: Border.all(
          color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInstructionItem(
              Icons.face, 'certification_photo.instruction1'.tr()),
          _buildInstructionItem(
              Icons.visibility, 'certification_photo.instruction2'.tr()),
          _buildInstructionItem(
              Icons.wb_sunny_outlined, 'certification_photo.instruction3'.tr()),
          _buildInstructionItem(
              Icons.camera_alt, 'certification_photo.instruction4'.tr()),
        ],
      ),
    );
  }

  Widget _buildInstructionItem(IconData icon, String text) {
    return Builder(
      builder: (context) => Padding(
        padding: EdgeInsets.symmetric(
            vertical: AppThemeSystem.getElementSpacing(context) / 2),
        child: Row(
          children: [
            Icon(icon,
                color: AppThemeSystem.primaryColor,
                size: AppThemeSystem.getDeviceType(context) == DeviceType.mobile
                    ? 20
                    : 24),
            SizedBox(width: AppThemeSystem.getElementSpacing(context)),
            Expanded(
              child: Text(
                text,
                style: AppThemeSystem.getTextStyle(
                  context,
                  FontSizeType.body2,
                  color: AppThemeSystem.getSecondaryTextColor(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return Column(
      children: [
        if (_photoFile != null) ...[
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _showImageSourceOptions,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppThemeSystem.primaryColor),
                    padding: EdgeInsets.symmetric(
                        vertical: AppThemeSystem.getElementSpacing(context)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                          AppThemeSystem.getBorderRadius(
                              context, BorderRadiusType.medium)),
                    ),
                  ),
                  child: Text(
                    'certification_photo.change_photo'.tr(),
                    style: AppThemeSystem.getTextStyle(
                      context,
                      FontSizeType.body1,
                      color: AppThemeSystem.primaryColor,
                    ),
                  ),
                ),
              ),
              SizedBox(width: AppThemeSystem.getElementSpacing(context)),
              Expanded(
                child: ElevatedButton(
                  onPressed:
                      _photoFile != null && !_isLoading ? _submitPhoto : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppThemeSystem.primaryColor,
                    padding: EdgeInsets.symmetric(
                        vertical: AppThemeSystem.getElementSpacing(context)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                          AppThemeSystem.getBorderRadius(
                              context, BorderRadiusType.medium)),
                    ),
                  ),
                  child: _isLoading
                      ? CircularProgressIndicator(
                          color: AppThemeSystem.whiteColor)
                      : Text(
                          'certification_photo.validate_photo'.tr(),
                          style: AppThemeSystem.getTextStyle(
                            context,
                            FontSizeType.body1,
                            color: AppThemeSystem.whiteColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ] else ...[
          ElevatedButton(
            onPressed: _showImageSourceOptions,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppThemeSystem.primaryColor,
              padding: EdgeInsets.symmetric(
                vertical: AppThemeSystem.getVerticalPadding(context),
                horizontal: AppThemeSystem.getHorizontalPadding(context),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                    AppThemeSystem.getBorderRadius(
                        context, BorderRadiusType.medium)),
              ),
            ),
            child: Text(
              'certification_photo.take_photo'.tr(),
              style: AppThemeSystem.getTextStyle(
                context,
                FontSizeType.body1,
                color: AppThemeSystem.whiteColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
