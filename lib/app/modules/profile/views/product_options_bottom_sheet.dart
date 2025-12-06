// lib/app/modules/profile/views/widgets/product_options_bottom_sheet.dart
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';

class ProductOptionsBottomSheet extends StatelessWidget {
  final VoidCallback onModify;
  final VoidCallback onDelete;
  final VoidCallback onMove;
  final VoidCallback onBoost; // Nouveau paramètre pour le boost
  final int selectionCount;
  final bool isMoveEnabled; // Nouveau paramètre

  const ProductOptionsBottomSheet({
    super.key,
    required this.onModify,
    required this.onDelete,
    required this.onMove,
    required this.onBoost,
    required this.selectionCount,
    this.isMoveEnabled = true, // Par défaut activé
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Text(
                  selectionCount == 1
                      ? 'product_options.one_item_selected'.tr()
                      : '$selectionCount ${'product_options.items_selected'.tr()}',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Divider(color: Colors.grey[800]),
          // Option Modifier (seulement si un seul élément est sélectionné)
          if (selectionCount == 1)
            ListTile(
              leading: Icon(Icons.edit, color: Colors.white),
              title: Text(
                'edit'.tr(),
                style: TextStyle(color: Colors.white),
              ),
              onTap: onModify,
            ),
          // Option Booster votre produit (seulement si un seul élément est sélectionné)
          if (selectionCount == 1)
            ListTile(
              leading: Icon(Icons.rocket_launch, color: Colors.purple),
              title: Text(
                'product_options.boost_your_product'.tr(),
                style: TextStyle(color: Colors.purple),
              ),
              subtitle: Text(
                'product_options.increase_visibility_product'.tr(),
                style: TextStyle(color: Colors.grey[500], fontSize: 12),
              ),
              onTap: onBoost,
            ),
          // Option Supprimer
          ListTile(
            leading: Icon(Icons.delete, color: Colors.red[400]),
            title: Text(
              'delete'.tr(),
              style: TextStyle(color: Colors.red[400]),
            ),
            onTap: onDelete,
          ),
          // Option Déplacer - avec contrôle d'activation
          ListTile(
            enabled: isMoveEnabled,
            leading: Icon(
              Icons.drive_file_move,
              color: isMoveEnabled ? ngoma.primaryColor : Colors.grey[600],
            ),
            title: Text(
              'product_options.move_to_another_package'.tr(),
              style: TextStyle(
                color: isMoveEnabled ? ngoma.primaryColor : Colors.grey[600],
              ),
            ),
            subtitle: !isMoveEnabled
                ? Text(
                    'product_options.move_disabled_in_all_tab'.tr(),
                    style: TextStyle(
                      color: Colors.grey[500],
                      fontSize: 12,
                    ),
                  )
                : null,
            onTap: isMoveEnabled ? onMove : null,
          ),
          SizedBox(height: 16),
        ],
      ),
    );
  }
}
