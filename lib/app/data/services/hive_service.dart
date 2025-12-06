import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:eachat/app/data/models/home_cache_model.dart';
import 'package:eachat/app/data/models/cached_product.dart';

class HiveService extends GetxService {
  @override
  Future<void> onInit() async {
    super.onInit();
    await initHive();
  }

  /// Initialise Hive avec tous les adaptateurs nécessaires
  static Future<void> initHive() async {
    try {
      if (kDebugMode) {
        print('🗂️ Initialisation de Hive...');
      }

      // Initialiser Hive Flutter
      await Hive.initFlutter();

      // Obtenir le répertoire des documents pour le stockage
      final appDocumentDir = await getApplicationDocumentsDirectory();
      Hive.init(appDocumentDir.path);

      // Enregistrer les adaptateurs de type
      if (!Hive.isAdapterRegistered(100)) {
        Hive.registerAdapter(HomeCacheModelAdapter());
      }

      if (!Hive.isAdapterRegistered(101)) {
        Hive.registerAdapter(CacheStatusAdapter());
      }

      if (!Hive.isAdapterRegistered(102)) {
        Hive.registerAdapter(CachedProductAdapter());
      }

      if (!Hive.isAdapterRegistered(103)) {
        Hive.registerAdapter(CachedProductImageAdapter());
      }

      if (!Hive.isAdapterRegistered(104)) {
        Hive.registerAdapter(CachedUserAdapter());
      }

      if (!Hive.isAdapterRegistered(105)) {
        Hive.registerAdapter(CachedLocationAdapter());
      }

      if (!Hive.isAdapterRegistered(106)) {
        Hive.registerAdapter(CachedCategoryAdapter());
      }

      if (kDebugMode) {
        print('✅ Hive initialisé avec succès');
        print('📁 Répertoire Hive: ${appDocumentDir.path}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de l\'initialisation de Hive: $e');
      }
      rethrow;
    }
  }

  /// Ferme toutes les boxes Hive
  static Future<void> closeHive() async {
    try {
      await Hive.close();
      if (kDebugMode) {
        print('🔒 Hive fermé avec succès');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la fermeture de Hive: $e');
      }
    }
  }

  /// Supprime toutes les données Hive (pour débogage)
  static Future<void> clearAllHiveData() async {
    try {
      await Hive.deleteFromDisk();
      if (kDebugMode) {
        print('🧹 Toutes les données Hive supprimées');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la suppression des données Hive: $e');
      }
    }
  }

  @override
  void onClose() {
    // Ne pas fermer Hive ici car d'autres services peuvent l'utiliser
    super.onClose();
  }
}
