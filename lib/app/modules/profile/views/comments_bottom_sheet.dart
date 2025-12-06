// comments_bottom_sheet.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/ngoma_comment.dart';
import 'package:eachat/app/data/models/ngoma_user.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import '../controllers/profile_controller.dart';

class CommentsBottomSheet extends StatefulWidget {
  final int userId;
  final String username;

  const CommentsBottomSheet({
    super.key,
    required this.userId,
    required this.username,
  });

  @override
  State<CommentsBottomSheet> createState() => _CommentsBottomSheetState();
}

class _CommentsBottomSheetState extends State<CommentsBottomSheet> {
  final ProfileController controller = Get.find<ProfileController>();
  final ScrollController _scrollController = ScrollController();
  bool _isCurrentUser = false;
  bool _isLoading = true;
  bool _isLoadingMore = false;

  // Liste locale pour afficher les commentaires
  RxList<Comment> displayComments = <Comment>[].obs;

  @override
  void initState() {
    super.initState();
    _checkIfCurrentUser();
    _loadInitialComments();

    // Add scroll listener for pagination
    _scrollController.addListener(_scrollListener);

    // Important: écouter directement le provider pour les mises à jour
    ever(controller.commentProvider.receivedCommentsRx, (comments) {
      print(
          "🌟 Provider updated with ${comments.length} comments, updating display");
      displayComments.value = List<Comment>.from(comments);
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollListener() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      // User is near the bottom, load more if available
      _loadMoreComments();
    }
  }

  Future<void> _loadMoreComments() async {
    // Check if we're already loading or if there's no more data
    if (_isLoadingMore || !controller.commentProvider.hasMoreData) return;

    setState(() {
      _isLoadingMore = true;
    });

    try {
      print("📜 Loading more comments...");

      // Access the provider directly for pagination
      await controller.commentProvider.fetchUserComments(widget.userId);

      // Check the results
      print(
          "📜 After pagination, display list now has ${displayComments.length} comments");
      print(
          "📜 Provider now has ${controller.commentProvider.receivedComments.length} comments");
    } catch (e) {
      print('❌ Error loading more comments: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
        });
      }
    }
  }

  Future<void> _loadInitialComments() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      print("📜 Loading initial comments for user ${widget.userId}");

      // Reset the provider
      await controller.commentProvider.refreshComments(widget.userId);

      // Get comments directly from provider
      displayComments.value =
          List<Comment>.from(controller.commentProvider.receivedComments);

      print(
          "📜 Initial load complete, loaded ${displayComments.length} comments");
    } catch (e) {
      print('❌ Error loading comments: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _checkIfCurrentUser() {
    final currentUserId = Get.find<TempStorageService>().getUserId();
    if (currentUserId != null) {
      _isCurrentUser = currentUserId == widget.userId;
    }
  }

  void _showAddCommentBottomSheet() {
    // Créer un User temporaire pour le destinataire
    final receiver = User(
      id: widget.userId.toString(),
      username: widget.username,
      firstname: "", // Champs obligatoires, mais non utilisés ici
      lastname: "",
      mobileNumber: "",
      birthday: DateTime.now(),
      gender: "other",
      accountType: "personal",
      createdAt: DateTime.now(),
    );

    controller.showAddCommentBottomSheet(receiver);
  }

  Widget _buildCommentItem(Comment comment) {
    return Padding(
      padding: EdgeInsets.symmetric(
          vertical: context.elementSpacing / 2,
          horizontal: context.horizontalPadding),
      child: Container(
        padding: EdgeInsets.all(context.elementSpacing),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: context.borderRadius(BorderRadiusType.medium),
          border: Border.all(
            color: context.borderColor,
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: context.isTabletOrLarger ? 24 : 20,
                  backgroundColor: context.backgroundColor,
                  child: Icon(
                    Icons.person,
                    color: context.secondaryTextColor,
                    size: context.isTabletOrLarger ? 28 : 24,
                  ),
                ),
                SizedBox(width: context.elementSpacing),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        comment.senderUsername,
                        style: context.subtitle1.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _getTimeAgo(DateTime.parse(comment.created)),
                        style: context.caption.copyWith(
                          color: context.secondaryTextColor,
                        ),
                      ),
                      SizedBox(height: context.elementSpacing / 2),
                      // Affichage des étoiles pour le rating
                      Row(
                        children: List.generate(
                          5,
                          (index) => Icon(
                            Icons.star,
                            size: context.isTabletOrLarger ? 18 : 16,
                            color: index < comment.rating
                                ? AppThemeSystem.warningColor
                                : context.secondaryTextColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: context.elementSpacing),
            Text(
              comment.content,
              style: context.body2.copyWith(
                color: context.secondaryTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getTimeAgo(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);
    if (difference.inMinutes < 1) {
      return 'comments_section.just_now'.tr();
    } else if (difference.inHours < 1) {
      return 'comments_section.minutes_ago'
          .tr(namedArgs: {'count': difference.inMinutes.toString()});
    } else if (difference.inDays < 1) {
      return 'comments_section.hours_ago'
          .tr(namedArgs: {'count': difference.inHours.toString()});
    } else if (difference.inDays < 30) {
      return 'comments_section.days_ago'
          .tr(namedArgs: {'count': difference.inDays.toString()});
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return 'comments_section.months_ago'
          .tr(namedArgs: {'count': months.toString()});
    } else {
      final years = (difference.inDays / 365).floor();
      return 'comments_section.years_ago'
          .tr(namedArgs: {'count': years.toString()});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: context.isTabletOrLarger
          ? MediaQuery.of(context).size.width * 0.9
          : double.infinity,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height *
            (context.isTabletOrLarger ? 0.8 : 0.75),
        minHeight: context.isTabletOrLarger ? 400 : 300,
        maxWidth: context.isTabletOrLarger ? 600 : double.infinity,
      ),
      decoration: BoxDecoration(
        color: context.backgroundColor,
        borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppThemeSystem.getBorderRadius(
                context, BorderRadiusType.large))),
      ),
      child: Column(
        children: [
          Container(
            width: context.isTabletOrLarger ? 50 : 40,
            height: context.isTabletOrLarger ? 5 : 4,
            margin: EdgeInsets.symmetric(vertical: context.elementSpacing),
            decoration: BoxDecoration(
              color: context.secondaryTextColor,
              borderRadius: context.borderRadius(BorderRadiusType.small),
            ),
          ),

          Padding(
            padding:
                EdgeInsets.symmetric(horizontal: context.horizontalPadding),
            child: Row(
              children: [
                Icon(
                  Icons.comment,
                  color: context.colors.primary,
                  size: context.isTabletOrLarger ? 28 : 24,
                ),
                SizedBox(width: context.elementSpacing / 2),
                Expanded(
                  child: Text(
                    'comments_section.comments_on_user'
                        .tr(namedArgs: {'username': widget.username}),
                    style: context.h6.copyWith(
                      color: context.primaryTextColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: context.sectionSpacing / 2),

          // Bouton d'ajout de commentaire (seulement si ce n'est pas le profil actuel)
          if (!_isCurrentUser)
            Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: context.horizontalPadding,
                  vertical: context.elementSpacing / 2),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _showAddCommentBottomSheet,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.colors.primary,
                    foregroundColor: context.colors.onPrimary,
                    padding:
                        EdgeInsets.symmetric(vertical: context.elementSpacing),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          context.borderRadius(BorderRadiusType.medium),
                    ),
                  ),
                  icon: Icon(
                    Icons.rate_review,
                    color: context.colors.onPrimary,
                    size: context.isTabletOrLarger ? 22 : 18,
                  ),
                  label: Text(
                    'comments_section.add_comment'.tr(),
                    style: context.button.copyWith(
                      fontWeight: FontWeight.bold,
                      color: context.colors.onPrimary,
                    ),
                  ),
                ),
              ),
            ),

          Expanded(
            child: _isLoading
                ? Center(
                    child: CircularProgressIndicator(
                      color: context.colors.primary,
                    ),
                  )
                : Obx(() {
                    final comments = displayComments;
                    print(
                        "🎯 Rendering ${comments.length} comments in the list");

                    if (comments.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.chat_bubble_outline,
                              size: context.isTabletOrLarger ? 80 : 64,
                              color: context.secondaryTextColor,
                            ),
                            SizedBox(height: context.sectionSpacing / 2),
                            Text(
                              'comments_section.no_comments_yet'.tr(),
                              style: context.subtitle1.copyWith(
                                color: context.secondaryTextColor,
                              ),
                            ),
                            SizedBox(height: context.elementSpacing / 2),
                            if (!_isCurrentUser)
                              Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: context.horizontalPadding * 2,
                                ),
                                child: Text(
                                  'comments_section.be_first_to_review'.tr(),
                                  textAlign: TextAlign.center,
                                  style: context.body2.copyWith(
                                    color: context.secondaryTextColor,
                                  ),
                                ),
                              ),
                            if (_isCurrentUser && comments.isEmpty)
                              ElevatedButton(
                                onPressed: _loadInitialComments,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: context.colors.primary,
                                  foregroundColor: context.colors.onPrimary,
                                ),
                                child: Text('comments_section.refresh'.tr()),
                              ),
                          ],
                        ),
                      );
                    }

                    // Display comment list
                    return RefreshIndicator(
                      onRefresh: _loadInitialComments,
                      color: context.colors.primary,
                      child: Column(
                        children: [
                          Expanded(
                            child: ListView.builder(
                              controller: _scrollController,
                              physics: const AlwaysScrollableScrollPhysics(),
                              itemCount: comments.length,
                              itemBuilder: (context, index) {
                                // Debug ID du commentaire pour vérifier
                                print(
                                    "🆔 Rendering comment ID: ${comments[index].id} at index $index");
                                return _buildCommentItem(comments[index]);
                              },
                            ),
                          ),

                          // Loading more indicator
                          if (_isLoadingMore)
                            Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: context.elementSpacing,
                              ),
                              child: Center(
                                child: SizedBox(
                                  width: context.isTabletOrLarger ? 28 : 24,
                                  height: context.isTabletOrLarger ? 28 : 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: context.colors.primary,
                                  ),
                                ),
                              ),
                            ),

                          // Afficher un indicateur s'il y a plus de données à charger
                          if (controller.commentProvider.hasMoreData &&
                              !_isLoadingMore)
                            Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: context.elementSpacing,
                              ),
                              child: Center(
                                child: Text(
                                  "Scrollez pour voir plus de commentaires",
                                  style: context.caption.copyWith(
                                    color: context.secondaryTextColor,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  }),
          ),
        ],
      ),
    );
  }
}
