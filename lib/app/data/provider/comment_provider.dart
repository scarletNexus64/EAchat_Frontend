import 'package:get/get.dart';
import 'package:eachat/app/data/models/ngoma_comment.dart';
import '../services/comment_service.dart';

class CommentProvider extends GetxController {
  final CommentService _commentService;

  CommentProvider({required CommentService commentService})
      : _commentService = commentService;
  final RxList<Comment> receivedCommentsRx = <Comment>[].obs;
  final RxList<Comment> sentCommentsRx = <Comment>[].obs;
  final RxBool isLoadingRx = false.obs;
  final RxString errorRx = ''.obs;
  final RxInt currentPageRx = 1.obs;
  final RxBool hasMoreDataRx = true.obs;
  final RxBool isLoadingMoreRx = false.obs;
  final RxInt totalCountRx = 0.obs;

  // Getters
  List<Comment> get receivedComments => receivedCommentsRx;
  List<Comment> get sentComments => sentCommentsRx;
  bool get isLoading => isLoadingRx.value;
  bool get isLoadingMore => isLoadingMoreRx.value;
  bool get hasMoreData => hasMoreDataRx.value;
  String get error => errorRx.value;
  int get totalCount => totalCountRx.value;

  Future<void> refreshComments(int userId, {String type = 'received'}) async {
    currentPageRx.value = 1;
    hasMoreDataRx.value = true;

    if (type == 'received') {
      receivedCommentsRx.clear();
    } else {
      sentCommentsRx.clear();
    }

    await fetchUserComments(userId, type: type);
  }

  Future<void> fetchUserComments(int userId, {String type = 'received'}) async {
    // Don't allow duplicate requests
    if ((isLoadingRx.value || isLoadingMoreRx.value) &&
        currentPageRx.value == 1) {
      print("⚠️ Already loading first page, ignoring duplicate request");
      return;
    }

    if (isLoadingMoreRx.value && currentPageRx.value > 1) {
      print("⚠️ Already loading more data, ignoring duplicate request");
      return;
    }

    if (currentPageRx.value > 1 && !hasMoreDataRx.value) {
      print("⚠️ No more data to load, ignoring request");
      return;
    }

    try {
      if (currentPageRx.value == 1) {
        isLoadingRx.value = true;
      } else {
        isLoadingMoreRx.value = true;
      }
      errorRx.value = '';

      print(
          '🔍 Fetching comments for user $userId (type: $type, page: ${currentPageRx.value})');

      final response = await _commentService.getCommentsByUser(
        userId: userId,
        type: type,
        page: currentPageRx.value,
      );

      final List<dynamic> results = response['results'];
      final bool hasMore = response['has_more'];
      if (currentPageRx.value == 1 && response.containsKey('total_count')) {
        totalCountRx.value = response['total_count'];
        if (response.containsKey('total_items')) {
          totalCountRx.value = response['total_items'];
        }
        print('📊 Set total count to: ${totalCountRx.value}');
      }

      print('📦 Received ${results.length} comments, has more: $hasMore');

      if (results.isEmpty) {
        hasMoreDataRx.value = false;
        print('⚠️ No comments found in this page');
      } else {
        try {
          final List<Comment> comments = [];

          for (var item in results) {
            try {
              print('🔎 Processing comment item: $item');
              comments.add(Comment.fromJson(item));
            } catch (e) {
              print('❌ Error parsing comment: $e');
            }
          }

          print('✅ Successfully parsed ${comments.length} comments');

          if (type == 'received') {
            if (currentPageRx.value == 1) {
              receivedCommentsRx.assignAll(comments);
            } else {
              final existingIds = receivedCommentsRx.map((c) => c.id).toSet();
              final newComments =
                  comments.where((c) => !existingIds.contains(c.id)).toList();

              print(
                  '✅ Adding ${newComments.length} new comments to received list');
              receivedCommentsRx.addAll(newComments);
            }
            print(
                '📋 Updated received comments, now has ${receivedCommentsRx.length} items');
          } else {
            if (currentPageRx.value == 1) {
              sentCommentsRx.assignAll(comments);
            } else {
              final existingIds = sentCommentsRx.map((c) => c.id).toSet();
              final newComments =
                  comments.where((c) => !existingIds.contains(c.id)).toList();

              sentCommentsRx.addAll(newComments);
            }
            print(
                '📋 Updated sent comments, now has ${sentCommentsRx.length} items');
          }

          hasMoreDataRx.value = hasMore;
          if (hasMore) {
            currentPageRx.value++;
            print(
                '📄 Incremented page to ${currentPageRx.value} for next request');
          }
        } catch (parseError) {
          print('❌ Error while processing comments: $parseError');
          errorRx.value =
              'Erreur lors du traitement des commentaires: $parseError';
        }
      }
    } catch (e) {
      print('❌ Error fetching comments: $e');
      errorRx.value = e.toString();
    } finally {
      isLoadingRx.value = false;
      isLoadingMoreRx.value = false;
    }
  }

  void resetPagination() {
    print('🔄 Resetting pagination');
    currentPageRx.value = 1;
    hasMoreDataRx.value = true;
    receivedCommentsRx.clear();
    sentCommentsRx.clear();
  }
}
