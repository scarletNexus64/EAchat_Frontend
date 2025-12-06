import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/ngoma_user.dart';
import 'package:eachat/app/modules/profile/controllers/profile_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class ImprovedAddCommentBottomSheet extends StatefulWidget {
  final User receiver;
  final VoidCallback? onCommentAdded;

  const ImprovedAddCommentBottomSheet({
    super.key,
    required this.receiver,
    this.onCommentAdded,
  });

  @override
  State<ImprovedAddCommentBottomSheet> createState() =>
      _ImprovedAddCommentBottomSheetState();
}

class _ImprovedAddCommentBottomSheetState
    extends State<ImprovedAddCommentBottomSheet>
    with SingleTickerProviderStateMixin {
  final controller = Get.find<ProfileController>();
  final commentController = TextEditingController();
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  int rating = 0;
  bool isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scaleAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    commentController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _closeSheet() {
    _animationController.reverse().then((_) {
      Get.back();
    });
  }

  void _submitComment() async {
    if (rating == 0) {
      Get.snackbar(
        'add_comment.error_title'.tr(),
        'add_comment.please_add_rating'.tr(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    // Le commentaire est maintenant facultatif, donc on ne vérifie plus s'il est vide

    setState(() {
      isSubmitting = true;
    });

    try {
      await controller.addComment(
        int.parse(widget.receiver.id!),
        commentController.text.trim(),
        rating,
      );

      // Montrer une animation de succès avant de fermer
      setState(() {
        isSubmitting = false;
      });

      // Fermer la bottom sheet avec animation
      _showSuccessAndClose();

      if (widget.onCommentAdded != null) {
        widget.onCommentAdded!();
      }
    } catch (e) {
      print('❌ Erreur lors de l\'envoi du commentaire: $e');
      setState(() {
        isSubmitting = false;
      });

      // Afficher l'erreur
      Get.snackbar(
        'add_comment.error_title'.tr(),
        '${'add_comment.unable_to_send_review'.tr()}: ${e.toString()}',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void _showSuccessAndClose() {
    // Montrer un feedback visuel de succès avant de fermer
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle,
                  color: AppThemeSystem.successColor,
                  size: 64,
                ),
                const SizedBox(height: 16),
                Text(
                  'add_comment.review_sent_success'.tr(),
                  style: context.h5.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    // Fermer le dialogue de succès et le bottom sheet après un délai
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) {
        Navigator.of(context).pop(); // Fermer le dialogue
        _closeSheet(); // Fermer le bottom sheet avec animation
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Calculer la hauteur maximale disponible pour la bottom sheet
    // (généralement 70% de la hauteur de l'écran)
    final maxHeight = MediaQuery.of(context).size.height * 0.7;

    return ScaleTransition(
      scale: _scaleAnimation,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: maxHeight,
        ),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(20),
          ),
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.black.withValues(alpha: 0.3)
                  : Colors.grey.withValues(alpha: 0.2),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: context.secondaryTextColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${'add_comment.leave_review_on'.tr()} ${widget.receiver.username}',
                              style: context.h5.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.close,
                                color: context.secondaryTextColor),
                            onPressed: _closeSheet,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(Icons.star, color: Colors.amber, size: 18),
                          SizedBox(width: 4),
                          Text(
                            'add_comment.rating'.tr(),
                            style: context.h6.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            ' *',
                            style: context.h6.copyWith(
                              color: AppThemeSystem.errorColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      // Étoiles responsives
                      LayoutBuilder(builder: (context, constraints) {
                        // Adapter la taille des étoiles en fonction de la largeur disponible
                        final availableWidth = constraints.maxWidth;
                        final starSize = availableWidth > 300 ? 32.0 : 24.0;

                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(5, (index) {
                            return TweenAnimationBuilder<double>(
                              tween: Tween<double>(
                                begin: 0.0,
                                end: index < rating ? 1.0 : 0.0,
                              ),
                              duration:
                                  Duration(milliseconds: 300 + (index * 50)),
                              builder: (context, value, child) {
                                return Transform.scale(
                                  scale: 0.8 + (0.2 * value),
                                  child: IconButton(
                                    icon: Icon(
                                      index < rating
                                          ? Icons.star
                                          : Icons.star_border,
                                      color: AppThemeSystem.warningColor,
                                      size: starSize,
                                    ),
                                    padding: EdgeInsets.zero,
                                    onPressed: () {
                                      setState(() {
                                        rating = index + 1;
                                      });
                                    },
                                  ),
                                );
                              },
                            );
                          }),
                        );
                      }),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(Icons.message,
                              color: context.secondaryTextColor, size: 18),
                          SizedBox(width: 4),
                          Text(
                            'add_comment.comment'.tr(),
                            style: context.h6.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            ' (${'add_comment.optional'.tr()})',
                            style: context.caption.copyWith(
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Limiter la hauteur du champ de texte pour éviter l'overflow
                      SizedBox(
                        height:
                            100, // Hauteur fixe pour éviter l'expansion excessive
                        child: TextField(
                          controller: commentController,
                          maxLines: null, // Permet le scroll interne
                          expands: true, // Remplir tout l'espace disponible
                          style: context.body1,
                          decoration: InputDecoration(
                            hintText:
                                'add_comment.write_comment_placeholder'.tr(),
                            hintStyle: context.caption,
                            filled: true,
                            fillColor:
                                Theme.of(context).brightness == Brightness.dark
                                    ? AppThemeSystem.grey800
                                    : AppThemeSystem.grey100,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.all(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          height: 50,
                          child: ElevatedButton(
                            onPressed: isSubmitting ? null : _submitComment,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: context.colors.primary,
                              disabledBackgroundColor:
                                  context.secondaryTextColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 5,
                              shadowColor:
                                  context.colors.primary.withValues(alpha: 0.5),
                            ),
                            child: isSubmitting
                                ? SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      color: context.colors.onPrimary,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    'add_comment.send'.tr(),
                                    style: context.button.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: context.colors.onPrimary,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                      // Ajouter un espace supplémentaire en bas pour le padding
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
