// lib/app/modules/profile/views/widgets/package_selection_bottom_sheet.dart
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/ngoma_profile.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';

class PackageSelectionBottomSheet extends StatelessWidget {
  final List<UserPackage> packages;
  final Function(UserPackage) onPackageSelected;
  final int selectedCount;

  const PackageSelectionBottomSheet({
    super.key,
    required this.packages,
    required this.onPackageSelected,
    required this.selectedCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
      ),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey[600],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              selectedCount == 1
                  ? 'package_selection.move_single_product'.tr()
                  : 'package_selection.move_multiple_products'
                      .tr(namedArgs: {'count': selectedCount.toString()}),
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Divider(color: Colors.grey[800]),
          Expanded(
            child: ListView.builder(
              itemCount: packages.length,
              padding: EdgeInsets.symmetric(vertical: 8),
              itemBuilder: (context, index) {
                final package = packages[index];
                return _buildPackageCard(package);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPackageCard(UserPackage package) {
    // Déterminer l'icône et les couleurs selon le type de package
    IconData packageIcon;
    Color packageColor;
    bool isPremium = false;

    if (package.name == "Espace FREE") {
      packageIcon = Icons.star_border;
      packageColor = Colors.green[400]!;
    } else if (package.name.toLowerCase().contains("premium")) {
      packageIcon = Icons.star;
      packageColor = Colors.amber[400]!;
      isPremium = true;
    } else {
      packageIcon = Icons.category;
      packageColor = ngoma.primaryColor;
    }

    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.grey[850],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: Colors.grey[800]!,
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: () => onPackageSelected(package),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: packageColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  packageIcon,
                  color: packageColor,
                  size: 24,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      package.label ?? package.name,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (package.label != null &&
                            package.label != package.name)
                          Text(
                            package.name,
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        Text(
                          isPremium
                              ? 'package_selection.package_premium'.tr()
                              : 'package_selection.package_standard'.tr(),
                          style: TextStyle(
                            color: isPremium
                                ? Colors.amber[400]
                                : Colors.grey[400],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                color: Colors.grey[600],
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
