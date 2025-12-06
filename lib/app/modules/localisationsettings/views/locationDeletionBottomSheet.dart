import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/ngoma_location.dart';

class LocationDeletionBottomSheet extends StatefulWidget {
  final Location locationToDelete;
  final List<Location> availableLocations;
  final Function(int? newLocationId) onConfirmDelete;

  const LocationDeletionBottomSheet({
    super.key,
    required this.locationToDelete,
    required this.availableLocations,
    required this.onConfirmDelete,
  });

  @override
  State<LocationDeletionBottomSheet> createState() =>
      _LocationDeletionBottomSheetState();
}

class _LocationDeletionBottomSheetState
    extends State<LocationDeletionBottomSheet> {
  Location? selectedLocation;
  bool deleteWithoutTransfer = false;

  @override
  Widget build(BuildContext context) {
    // Filtrer pour exclure la localisation à supprimer
    final otherLocations = widget.availableLocations
        .where((loc) => loc.id != widget.locationToDelete.id)
        .toList();

    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Barre de titre avec indicateur de glissement
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[600],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Titre
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'delete_location_title'.tr(),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Sous-titre avec nom de la localisation
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              '${'deleting_location'.tr()}: ${widget.locationToDelete.name}',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[400],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Message d'information
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Colors.blue.withOpacity(0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Colors.blue[400],
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'transfer_products_info'.tr(),
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[300],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Liste des localisations disponibles
          if (otherLocations.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'choose_destination_location'.tr(),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Liste scrollable des localisations
            Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.3,
              ),
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: otherLocations.length,
                itemBuilder: (context, index) {
                  final location = otherLocations[index];
                  final isSelected = selectedLocation?.id == location.id;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          selectedLocation = location;
                          deleteWithoutTransfer = false;
                        });
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.green.withOpacity(0.2)
                              : Colors.grey[800],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color:
                                isSelected ? Colors.green : Colors.grey[700]!,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.location_on,
                              color:
                                  isSelected ? Colors.green : Colors.grey[400],
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    location.name,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                      color: isSelected
                                          ? Colors.green[300]
                                          : Colors.white,
                                    ),
                                  ),
                                  if (location.isDefault) ...[
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.orange.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        'default'.tr(),
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.orange[300],
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (isSelected)
                              Icon(
                                Icons.check_circle,
                                color: Colors.green,
                                size: 24,
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 16),

            // Divider
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 1,
                      color: Colors.grey[700],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'or'.tr(),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[500],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      height: 1,
                      color: Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
          ],

          // Option de suppression sans transfert
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: InkWell(
              onTap: () {
                setState(() {
                  deleteWithoutTransfer = !deleteWithoutTransfer;
                  selectedLocation = null;
                });
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: deleteWithoutTransfer
                      ? Colors.red.withOpacity(0.2)
                      : Colors.grey[800],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color:
                        deleteWithoutTransfer ? Colors.red : Colors.grey[700]!,
                    width: deleteWithoutTransfer ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_forever,
                      color:
                          deleteWithoutTransfer ? Colors.red : Colors.grey[400],
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'delete_without_transfer'.tr(),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: deleteWithoutTransfer
                                  ? Colors.red[300]
                                  : Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'warning_products_will_be_deleted'.tr(),
                            style: TextStyle(
                              fontSize: 12,
                              color: deleteWithoutTransfer
                                  ? Colors.red[200]
                                  : Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (deleteWithoutTransfer)
                      Icon(
                        Icons.check_circle,
                        color: Colors.red,
                        size: 24,
                      ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Boutons d'action
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                // Bouton Annuler
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Get.back(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: BorderSide(color: Colors.grey[600]!),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'cancel'.tr(),
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[300],
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                // Bouton Confirmer
                Expanded(
                  child: ElevatedButton(
                    onPressed: (selectedLocation != null ||
                            deleteWithoutTransfer)
                        ? () async {
                            if (deleteWithoutTransfer) {
                              // Afficher un dialog de confirmation supplémentaire
                              final confirm = await Get.dialog<bool>(
                                AlertDialog(
                                  backgroundColor: Colors.grey[850],
                                  title: Text(
                                    'final_confirmation'.tr(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  content: Text(
                                    'confirm_delete_all_products'.tr(),
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Get.back(result: false),
                                      child: Text(
                                        'cancel'.tr(),
                                        style:
                                            TextStyle(color: Colors.grey[400]),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () => Get.back(result: true),
                                      style: TextButton.styleFrom(
                                        foregroundColor: Colors.red,
                                      ),
                                      child: Text('delete'.tr()),
                                    ),
                                  ],
                                ),
                              );

                              if (confirm == true) {
                                Get.back();
                                widget.onConfirmDelete(null);
                              }
                            } else {
                              Get.back();
                              widget.onConfirmDelete(selectedLocation?.id);
                            }
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          deleteWithoutTransfer ? Colors.red : Colors.green,
                      disabledBackgroundColor: Colors.grey[700],
                      padding: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 8),
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      deleteWithoutTransfer
                          ? 'delete_permanently'.tr()
                          : 'transfer_and_delete'.tr(),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: MediaQuery.of(context).padding.bottom + 20),
        ],
      ),
    );
  }
}
