import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';
import 'package:path_provider/path_provider.dart';
import 'package:image_editor_plus/image_editor_plus.dart';

class ImageCropPage extends StatefulWidget {
  final String imagePath;
  final double? aspectRatio; // Optionnel, pour définir un ratio spécifique
  final bool
      showEditOptions; // Nouveau paramètre pour contrôler l'affichage des options

  const ImageCropPage({
    super.key,
    required this.imagePath,
    this.aspectRatio,
    this.showEditOptions = true, // Par défaut, afficher les options
  });

  @override
  State<ImageCropPage> createState() => _ImageCropPageState();
}

class _ImageCropPageState extends State<ImageCropPage> {
  Uint8List? imageData;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadImageFromPath();
  }

  Future<void> _loadImageFromPath() async {
    try {
      final file = File(widget.imagePath);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        setState(() {
          imageData = bytes;
          isLoading = false;
        });

        // Si showEditOptions est false, aller directement à l'éditeur
        if (!widget.showEditOptions) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _openImageEditor();
          });
        }
      } else {
        throw Exception('Fichier image non trouvé');
      }
    } catch (e) {
      debugPrint('Erreur lors du chargement de l\'image: $e');
      Get.back(result: null); // Erreur de chargement = annulation
      Get.snackbar(
        'Erreur',
        'Impossible de charger l\'image: ${e.toString()}',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<void> _openImageEditor() async {
    if (imageData == null) return;

    try {
      final editedImage = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ImageEditor(
            image: imageData,
          ),
        ),
      );

      if (editedImage != null) {
        // Sauvegarder l'image éditée dans un fichier temporaire
        final tempDir = await getTemporaryDirectory();
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final editedFile = File('${tempDir.path}/edited_$timestamp.jpg');
        await editedFile.writeAsBytes(editedImage);

        // Retourner le chemin du fichier édité
        Get.back(result: editedFile);
      } else {
        // L'utilisateur a annulé l'édition, retourner null pour indiquer l'annulation
        Get.back(result: null);
      }
    } catch (e) {
      debugPrint('Erreur lors de l\'édition de l\'image: $e');
      Get.snackbar(
        'Erreur',
        'Impossible d\'éditer l\'image: ${e.toString()}',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      Get.back(result: null); // Erreur = annulation
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // Empêcher la fermeture automatique
      onPopInvoked: (didPop) {
        if (!didPop) {
          // Annuler complètement la sélection d'image
          Get.back(result: null); // Retourner null pour indiquer l'annulation
        }
      },
      child: Scaffold(
        backgroundColor: ngoma.darkColor,
        appBar: AppBar(
          backgroundColor: ngoma.darkColor,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.close, color: ngoma.tertiaryColor),
            onPressed: () => Get.back(result: null), // Annuler la sélection
          ),
          title: Text(
            'Éditer l\'image',
            style: TextStyle(
              color: ngoma.tertiaryColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          actions: [
            if (!isLoading)
              IconButton(
                icon: Icon(Icons.edit, color: ngoma.primaryColor),
                onPressed: _openImageEditor,
              ),
          ],
        ),
        body: isLoading
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      valueColor:
                          AlwaysStoppedAnimation<Color>(ngoma.primaryColor),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Chargement de l\'image...',
                      style: TextStyle(
                        color: ngoma.tertiaryColor,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      child: imageData != null
                          ? Image.memory(
                              imageData!,
                              fit: BoxFit.contain,
                            )
                          : Center(
                              child: Text(
                                'Impossible de charger l\'image',
                                style: TextStyle(
                                  color: ngoma.tertiaryColor,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                    ),
                  ),
                  // N'afficher les options que si showEditOptions est true
                  if (widget.showEditOptions)
                    Container(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text(
                            'Appuyez sur le bouton d\'édition pour commencer',
                            style: TextStyle(
                              color: ngoma.tertiaryColor.withValues(alpha: 0.7),
                              fontSize: 14,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed:
                                  imageData != null ? _openImageEditor : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: ngoma.primaryColor,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.edit),
                              label: const Text(
                                'Commencer l\'édition',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: TextButton(
                              onPressed: () {
                                // Retourner l'image originale sans édition
                                Get.back(result: File(widget.imagePath));
                              },
                              child: Text(
                                'Utiliser sans édition',
                                style: TextStyle(
                                  color: ngoma.tertiaryColor
                                      .withValues(alpha: 0.7),
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
