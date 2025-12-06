// lib/app/data/services/package_service.dart
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../models/ngoma_package.dart';
import '../provider/package_provider.dart';

class PackageService extends GetxService {
  final PackageProvider _provider = Get.find<PackageProvider>();

  Future<List<Package>> getAllPackages() async {
    try {
      final response = await _provider.getAllPackages();

      if (response.statusCode == 200 && response.body != null) {
        // Check if response is a list or object
        if (response.body is List) {
          // Direct list response
          final List<dynamic> packagesData = response.body as List<dynamic>;
          
          final packages = packagesData
              .map((data) => Package.fromJson(data))
              .where((package) => package.active)
              .toList();

          if (kDebugMode) {
            print('✅ Successfully fetched ${packages.length} packages (direct list)');
          }

          return packages;
        } else if (response.body is Map<String, dynamic>) {
          // Object response with packages array
          final Map<String, dynamic> responseData = response.body;
          final List<dynamic> packagesData = responseData['packages'] ?? [];
          
          final packages = packagesData
              .map((data) => Package.fromJson(data))
              .where((package) => package.active)
              .toList();

          if (kDebugMode) {
            print('✅ Successfully fetched ${packages.length} packages (object wrapper)');
            if (responseData['currency_info'] != null) {
              print('💱 Currency info: ${responseData['currency_info']}');
            }
          }

          return packages;
        } else {
          if (kDebugMode) {
            print('❌ Unexpected response format: ${response.body.runtimeType}');
          }
          return [];
        }
      } else {
        if (kDebugMode) {
          print(
              '❌ Failed to fetch packages: ${response.statusCode} - ${response.body}');
        }
        return [];
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error in PackageService.getAllPackages: $e');
        print('📍 Stack trace: $stackTrace');
      }
      return [];
    }
  }

  Future<Map<String, List<Package>>> getPackagesByType() async {
    final packages = await getAllPackages();

    final Map<String, List<Package>> groupedPackages = {
      'storage': [],
      'certification': [],
      'premium': []
    };

    for (var package in packages) {
      if (package.isStorage) {
        groupedPackages['storage']!.add(package);
      } else if (package.isCertifClassic ||
          package.isCertifEco ||
          package.isCertifVip) {
        groupedPackages['certification']!.add(package);
      } else if (package.isPremium) {
        groupedPackages['premium']!.add(package);
      }
    }

    return groupedPackages;
  }
}
