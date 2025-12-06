// lib/app/data/services/profile_setting_service.dart

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:eachat/app/data/models/ngoma_profilesetting.dart';
import 'package:eachat/app/data/models/ngoma_user.dart';
import 'package:eachat/app/data/provider/profile_setting_provider.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/data/services/profile_service.dart';
import 'package:eachat/app/modules/profile/controllers/profile_controller.dart';
import 'package:eachat/app/modules/main/controllers/main_controller.dart';
import 'package:eachat/app/routes/app_pages.dart';

class ProfileSettingService extends GetxService {
  final ProfileSettingProvider _profileSettingProvider = Get.find();
  final TempStorageService _tempStorage = Get.find();

  Future<ProfileSettings?> getUserProfileSettings() async {
    try {
      final response = await _profileSettingProvider.getUserProfileSettings();

      if (response.statusCode == 200 && response.body != null) {
        final profileSettings = ProfileSettings.fromJson(response.body);

        if (kDebugMode) {
          print('✅ Profil récupéré avec succès');
          print('📱 Email verified: ${profileSettings.emailVerified}');
          print('📱 Phone verified: ${profileSettings.phoneVerified}');
          print(
              '📱 Email is registration method: ${profileSettings.emailIsRegistrationMethod}');
          print(
              '📱 Phone is registration method: ${profileSettings.phoneIsRegistrationMethod}');
        }

        return profileSettings;
      } else {
        if (kDebugMode) {
          print(
              '❌ Échec de récupération des paramètres: ${response.statusCode}');
          if (response.body != null) {
            print('❌ Erreur: ${response.body}');
          }
        }
        return null;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception dans getUserProfileSettings: $e');
      }
      return null;
    }
  }

  Future<dynamic> updateUserProfile({
    String? username,
    String? bio,
    String? accountType,
    String? email,
    String? mobileNumber,
    List<int>? categoryIds,
    File? profileImage,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (username != null) data['username'] = username;
      if (bio != null) data['bio'] = bio;
      if (accountType != null) data['accountType'] = accountType;
      if (email != null) data['email'] = email;
      if (mobileNumber != null) data['mobile_number'] = mobileNumber;
      if (categoryIds != null) data['category_ids'] = categoryIds;

      final response = await _profileSettingProvider.updateUserProfile(
        data,
        image: profileImage,
      );

      if (response.statusCode == 200) {
        if (kDebugMode) {
          print('✅ Profil mis à jour avec succès');

          if (response.body != null &&
              response.body['verification_needed'] != null) {
            final verificationNeeded = response.body['verification_needed'];
            print('📱 Vérification nécessaire: $verificationNeeded');
          }
        }

        // ✨ NOUVELLE SOLUTION: Synchronisation complète du cache après mise à jour
        try {
          if (kDebugMode) {
            print('🔄 Synchronisation du cache utilisateur...');
          }

          // 1. Récupérer les données fraîches du profil depuis l'API
          final profileService = Get.find<ProfileService>();
          final freshProfileData = await profileService.getUserProfile();

          if (freshProfileData != null) {
            if (kDebugMode) {
              print('✅ Données fraîches du profil récupérées');
            }

            // 2. Mettre à jour le cache local avec les données complètes
            final currentUser = _tempStorage.getCurrentUser();
            if (currentUser != null) {
              final updatedUser = User(
                id: currentUser.id,
                username: freshProfileData.username,
                firstname: currentUser.firstname,
                lastname: currentUser.lastname,
                mobileNumber: currentUser.mobileNumber,
                birthday: currentUser.birthday,
                gender: currentUser.gender,
                bio: freshProfileData.bio,
                profile: freshProfileData.profileImage,
                accountType: currentUser.accountType,
                token: currentUser.token,
                email: currentUser.email,
                settings: currentUser.settings,
                location:
                    freshProfileData.location?['name'] ?? currentUser.location,
                createdAt: currentUser.createdAt,
                emailVerified: currentUser.emailVerified,
                mobileVerified: currentUser.mobileVerified,
                isOnline: currentUser.isOnline,
                lastSeen: currentUser.lastSeen,
              );

              // Sauvegarder les données mises à jour dans le cache
              await _tempStorage.saveUserData(updatedUser);

              if (kDebugMode) {
                print('✅ Cache utilisateur synchronisé avec succès');
              }
            }

            // 3. Rafraîchir le contrôleur de profil si disponible
            if (Get.isRegistered<ProfileController>()) {
              final profileController = Get.find<ProfileController>();
              profileController.refreshProfile();

              if (kDebugMode) {
                print('✅ Contrôleur de profil rafraîchi');
              }
            }

            // 4. Rediriger automatiquement vers le profil mis à jour
            Future.delayed(Duration(milliseconds: 500), () {
              // Méthode 1: Via arguments si l'utilisateur n'est pas déjà sur MAIN
              if (Get.currentRoute != Routes.MAIN) {
                Get.offAllNamed(Routes.MAIN, arguments: {'initialPage': 3});
              } else {
                // Méthode 2: Si l'utilisateur est déjà sur MAIN, utiliser le contrôleur directement
                if (Get.isRegistered<MainController>()) {
                  final mainController = Get.find<MainController>();
                  mainController.navigateToProfile();
                } else {
                  // Fallback: forcer la navigation avec arguments
                  Get.offAllNamed(Routes.MAIN, arguments: {'initialPage': 3});
                }
              }

              if (kDebugMode) {
                print('🚀 Redirection vers le profil mis à jour (index 3)');
              }
            });
          }
        } catch (e) {
          if (kDebugMode) {
            print('⚠️ Erreur lors de la synchronisation du cache: $e');
          }
          // En cas d'erreur, faire une mise à jour partielle comme avant
          if (username != null &&
              response.body != null &&
              response.body['username'] != null) {
            await _tempStorage.updateUsername(response.body['username']);
          }
        }

        // Retourner les données mises à jour
        return response.body;
      } else if (response.statusCode == 400) {
        // Erreur de validation
        if (response.body != null && response.body['errors'] != null) {
          final errors = response.body['errors'] as Map<String, dynamic>;

          // Construire un message d'erreur détaillé
          List<String> errorMessages = [];

          if (errors['email'] != null) {
            final emailErrors = errors['email'];
            if (emailErrors is List && emailErrors.isNotEmpty) {
              errorMessages.add('Email: ${emailErrors.first}');
            }
          }

          if (errors['mobile_number'] != null) {
            final phoneErrors = errors['mobile_number'];
            if (phoneErrors is List && phoneErrors.isNotEmpty) {
              errorMessages.add('Téléphone: ${phoneErrors.first}');
            }
          }

          if (errors['username'] != null) {
            final usernameErrors = errors['username'];
            if (usernameErrors is List && usernameErrors.isNotEmpty) {
              errorMessages.add('Username: ${usernameErrors.first}');
            }
          }

          if (errorMessages.isNotEmpty) {
            throw Exception(errorMessages.join('\n'));
          } else {
            throw Exception('Erreur de validation des données');
          }
        }

        // Si pas d'erreurs spécifiques, utiliser le message général
        if (response.body != null && response.body['error'] != null) {
          throw Exception(response.body['error']);
        }

        throw Exception('Erreur lors de la mise à jour du profil');
      } else {
        if (kDebugMode) {
          print('❌ Échec de mise à jour du profil: ${response.statusCode}');
          if (response.body != null) {
            print('❌ Détails: ${response.body}');
          }
        }

        if (response.body != null && response.body['error'] != null) {
          throw response.body['error'];
        }

        return false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception dans updateUserProfile: $e');
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> checkUsernameAvailability(
      String username) async {
    try {
      final response =
          await _profileSettingProvider.checkUsernameAvailability(username);

      if (response.statusCode == 200 && response.body != null) {
        return {
          'available': response.body['available'] ?? false,
          'message': response.body['message'] ?? '',
        };
      } else if (response.statusCode == 401) {
        return {
          'available': false,
          'message': 'Session expirée. Veuillez vous reconnecter.',
        };
      } else {
        return {
          'available': false,
          'message':
              response.body?['message'] ?? 'Erreur lors de la vérification',
        };
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception dans checkUsernameAvailability: $e');
      }
      return {
        'available': false,
        'message': 'Erreur de connexion',
      };
    }
  }

  Future<VerificationResponse> verifyEmail(String token) async {
    try {
      final response =
          await _profileSettingProvider.verifyContact('email', token);

      if (response.statusCode == 200) {
        if (kDebugMode) {
          print('✅ Email vérifié avec succès');
        }

        return VerificationResponse.fromJson(response.body);
      } else {
        if (kDebugMode) {
          print('❌ Échec de vérification email: ${response.statusCode}');
          if (response.body != null) {
            print('❌ Erreur: ${response.body}');
          }
        }

        String errorMessage = 'Échec de la vérification';
        if (response.body != null && response.body['error'] != null) {
          errorMessage = response.body['error'];
        }

        return VerificationResponse(
          success: false,
          message: errorMessage,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception dans verifyEmail: $e');
      }
      return VerificationResponse(
        success: false,
        message: 'Une erreur est survenue: ${e.toString()}',
      );
    }
  }

  Future<VerificationResponse> verifyMobile(String otp) async {
    try {
      final response =
          await _profileSettingProvider.verifyContact('phone', otp);

      if (response.statusCode == 200) {
        if (kDebugMode) {
          print('✅ Numéro de téléphone vérifié avec succès');
        }

        return VerificationResponse.fromJson(response.body);
      } else {
        if (kDebugMode) {
          print('❌ Échec de vérification mobile: ${response.statusCode}');
          if (response.body != null) {
            print('❌ Erreur: ${response.body}');
          }
        }

        String errorMessage = 'Échec de la vérification';
        if (response.body != null && response.body['error'] != null) {
          errorMessage = response.body['error'];
        }

        return VerificationResponse(
          success: false,
          message: errorMessage,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception dans verifyMobile: $e');
      }
      return VerificationResponse(
        success: false,
        message: 'Une erreur est survenue: ${e.toString()}',
      );
    }
  }

  Future<VerificationResponse> resendVerification(String type) async {
    try {
      final response = await _profileSettingProvider.resendVerification(type);

      if (response.statusCode == 200) {
        if (kDebugMode) {
          print('✅ Code de vérification envoyé avec succès');
        }

        return VerificationResponse.fromJson(response.body);
      } else {
        if (kDebugMode) {
          print('❌ Échec d\'envoi du code: ${response.statusCode}');
          if (response.body != null) {
            print('❌ Erreur: ${response.body}');
          }
        }

        String errorMessage = 'Échec de l\'envoi du code';
        if (response.body != null && response.body['error'] != null) {
          errorMessage = response.body['error'];
        }

        return VerificationResponse(
          success: false,
          message: errorMessage,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception dans resendVerification: $e');
      }
      return VerificationResponse(
        success: false,
        message: 'Une erreur est survenue: ${e.toString()}',
      );
    }
  }
}
