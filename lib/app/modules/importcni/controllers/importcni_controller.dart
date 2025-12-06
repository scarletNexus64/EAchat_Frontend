// lib/app/modules/importcni/controllers/importcni_controller.dart

import 'dart:io';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:image_picker/image_picker.dart';
import 'package:eachat/app/data/services/cni_verification_service.dart';
import 'package:eachat/app/utils/image_crop_page.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class ImportcniController extends GetxController {
  final CNIVerificationService _cniService = Get.find<CNIVerificationService>();
  final ImagePicker _picker = ImagePicker();

  // Type de document et configuration
  final RxString documentType = 'cni'.obs;
  final RxBool requiresVerso = true.obs;

  // Images sélectionnées
  final Rx<File?> rectoImage = Rx<File?>(null);
  final Rx<File?> versoImage = Rx<File?>(null);

  // État du chargement
  final RxBool isLoading = false.obs;

  // Labels dynamiques selon le type de document
  String get rectoLabel {
    switch (documentType.value) {
      case 'cni':
        return 'import_cni.cni_front'.tr();
      case 'passport':
        return 'import_cni.passport_identity_page'.tr();
      case 'receipt':
        return 'import_cni.receipt_document'.tr();
      default:
        return 'import_cni.document_front'.tr();
    }
  }

  String get versoLabel => 'import_cni.cni_back'.tr();

  String get documentTitle {
    switch (documentType.value) {
      case 'cni':
        return 'import_cni.cni_title'.tr();
      case 'passport':
        return 'import_cni.passport_title'.tr();
      case 'receipt':
        return 'import_cni.receipt_title'.tr();
      default:
        return 'import_cni.document_title'.tr();
    }
  }

  List<String> get instructions {
    switch (documentType.value) {
      case 'cni':
        return [
          'import_cni.cni_instruction1'.tr(),
          'import_cni.cni_instruction2'.tr(),
          'import_cni.cni_instruction3'.tr(),
          'import_cni.cni_instruction4'.tr(),
        ];
      case 'passport':
        return [
          'import_cni.passport_instruction1'.tr(),
          'import_cni.passport_instruction2'.tr(),
          'import_cni.passport_instruction3'.tr(),
          'import_cni.passport_instruction4'.tr(),
        ];
      case 'receipt':
        return [
          'import_cni.receipt_instruction1'.tr(),
          'import_cni.receipt_instruction2'.tr(),
          'import_cni.receipt_instruction3'.tr(),
          'import_cni.receipt_instruction4'.tr(),
        ];
      default:
        return [];
    }
  }

  @override
  void onInit() {
    super.onInit();
    // Récupérer les arguments passés
    final args = Get.arguments as Map<String, dynamic>?;
    if (args != null) {
      documentType.value = args['documentType'] ?? 'cni';
      requiresVerso.value = args['requiresVerso'] ?? true;
    }
  }

  // Sélectionner une image (recto ou verso)
  Future<void> selectImage(bool isRecto) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );

      if (pickedFile != null) {
        // Rediriger vers la page de recadrage
        final croppedFile = await Get.to<File>(
          () => ImageCropPage(
            imagePath: pickedFile.path,
            aspectRatio: 1.6, // Ratio pour les documents d'identité
            showEditOptions: false,
          ),
        );

        if (croppedFile != null) {
          if (isRecto) {
            rectoImage.value = croppedFile;
          } else {
            versoImage.value = croppedFile;
          }
        }
      }
    } catch (e) {
      Get.snackbar(
        'error'.tr(),
        'import_cni.image_selection_error'.tr(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  // Prendre une photo avec la caméra
  Future<void> takePhoto(bool isRecto) async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
      );

      if (photo != null) {
        // Rediriger vers la page de recadrage
        final croppedFile = await Get.to<File>(
          () => ImageCropPage(
            imagePath: photo.path,
            aspectRatio: 1.6, // Ratio pour les documents d'identité
            showEditOptions: false,
          ),
        );

        if (croppedFile != null) {
          if (isRecto) {
            rectoImage.value = croppedFile;
          } else {
            versoImage.value = croppedFile;
          }
        }
      }
    } catch (e) {
      Get.snackbar(
        'error'.tr(),
        'import_cni.take_photo_error'.tr(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  // Supprimer une image
  void removeImage(bool isRecto) {
    if (isRecto) {
      rectoImage.value = null;
    } else {
      versoImage.value = null;
    }
  }

  // Vérifier si le formulaire est valide
  bool get isFormValid {
    if (rectoImage.value == null) return false;
    if (requiresVerso.value && versoImage.value == null) return false;
    return true;
  }

  // Soumettre les documents
  Future<void> submitDocuments() async {
    if (!isFormValid) {
      Get.snackbar(
        'warning'.tr(),
        requiresVerso.value
            ? 'import_cni.add_both_sides_warning'.tr()
            : 'import_cni.add_document_warning'.tr(),
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
      return;
    }

    isLoading.value = true;

    try {
      final result = await _cniService.uploadDocuments(
        documentType: documentType.value,
        rectoPath: rectoImage.value!.path,
        versoPath: requiresVerso.value ? versoImage.value?.path : null,
      );

      if (result['success']) {
        Get.snackbar(
          'success'.tr(),
          'import_cni.documents_submitted_successfully'.tr(),
          backgroundColor: Colors.green,
          colorText: Colors.white,
        );

        // Retourner à la page précédente ou continuer le flow
        print('✅ ImportCNI: Returning true after successful upload');
        print('🔙 ImportCNI: Calling Get.back(result: true)');
        Get.back(result: true);
        print('🔙 ImportCNI: Get.back() called');

        // Solution alternative : navigation directe si on est dans le flux certification
        final currentRoute = Get.currentRoute;
        print('📍 ImportCNI: Current route is: $currentRoute');
        if (currentRoute.contains('importcni')) {
          print('🚀 ImportCNI: Alternative navigation to photo...');
          await Future.delayed(Duration(milliseconds: 500)); // Petit délai
          Get.toNamed('/certification-photo');
        }
      } else {
        Get.snackbar(
          'error'.tr(),
          result['message'] ?? 'import_cni.submission_error'.tr(),
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      Get.snackbar(
        'error'.tr(),
        'import_cni.error_occurred'.tr(args: [e.toString()]),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Options pour sélectionner une image
  void showImageSourceOptions(bool isRecto) {
    Get.bottomSheet(
      Builder(
        builder: (context) => Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppThemeSystem.getSurfaceColor(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'import_cni.choose_source'.tr(),
                style: AppThemeSystem.getTextStyle(
                  context,
                  FontSizeType.h6,
                  fontWeight: FontWeight.bold,
                  color: AppThemeSystem.getPrimaryTextColor(context),
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: Icon(Icons.photo_library,
                    color: AppThemeSystem.primaryColor),
                title: Text(
                  'import_cni.gallery'.tr(),
                  style: AppThemeSystem.getTextStyle(
                    context,
                    FontSizeType.body1,
                    color: AppThemeSystem.getPrimaryTextColor(context),
                  ),
                ),
                onTap: () {
                  Get.back();
                  selectImage(isRecto);
                },
              ),
              ListTile(
                leading:
                    Icon(Icons.camera_alt, color: AppThemeSystem.primaryColor),
                title: Text(
                  'import_cni.camera'.tr(),
                  style: AppThemeSystem.getTextStyle(
                    context,
                    FontSizeType.body1,
                    color: AppThemeSystem.getPrimaryTextColor(context),
                  ),
                ),
                onTap: () {
                  Get.back();
                  takePhoto(isRecto);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
