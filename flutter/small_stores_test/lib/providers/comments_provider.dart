import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/app_logger.dart';
import '../models/commentsmodel.dart';
import '../services/api_service.dart';
import '../services/comment_service.dart';
import '../services/user_api.dart';
import '../core/constants/variables.dart'
    show a_connection_error, a_error_loading_data, a_user_type_default;

typedef CommentsInstance = ({int productId, int userId, Object instanceKey});

final commentsProvider = AsyncNotifierProvider.autoDispose
    .family<CommentsNotifier, CommentsState, CommentsInstance>(
      CommentsNotifier.new,
    );

class CommentsState {
  const CommentsState._({
    this.comments = const [],
    this.authorNames = const {},
    this.error,
    this.isSubmitting = false,
  });

  final List<CommentModel> comments;
  final Map<int, String> authorNames;
  final String? error;
  final bool isSubmitting;

  CommentsState withSubmitting(bool submitting) {
    return CommentsState._(
      comments: comments,
      authorNames: authorNames,
      error: error,
      isSubmitting: submitting,
    );
  }
}

class CommentsNotifier extends AsyncNotifier<CommentsState> {
  CommentsNotifier(this._instance);

  final CommentsInstance _instance;
  final _api = ApiService();
  late final _comments = CommentService(apiService: _api);
  late final _users = UserApi(apiService: _api);
  int _pendingSubmissions = 0;

  @override
  Future<CommentsState> build() async {
    try {
      final comments = await _comments.fetchComments(_instance.productId);
      final authorNames = <int, String>{};
      for (final comment in comments) {
        final authorId = comment.user_id;
        if (!authorNames.containsKey(authorId)) {
          authorNames[authorId] = await _authorName(authorId);
        }
      }
      return CommentsState._(
        comments: List.unmodifiable(comments),
        authorNames: Map.unmodifiable(authorNames),
        isSubmitting: _pendingSubmissions > 0,
      );
    } catch (error) {
      AppLogger.log('Error fetching comments: $error');
      final message = switch (error) {
        DioException(
          type: DioExceptionType.connectionError ||
              DioExceptionType.connectionTimeout ||
              DioExceptionType.sendTimeout ||
              DioExceptionType.receiveTimeout,
        ) =>
          a_connection_error,
        _ => a_error_loading_data,
      };
      return CommentsState._(
        error: message,
        isSubmitting: _pendingSubmissions > 0,
      );
    }
  }

  Future<CommentModel> addComment(String text) async {
    final requestRef = ref;
    _pendingSubmissions++;
    _publishSubmitting();
    try {
      final comment = await _comments.addComment(
        _instance.productId,
        _instance.userId,
        text,
      );
      if (!requestRef.mounted) return comment;

      final authorName = await _authorName(comment.user_id);
      if (!requestRef.mounted) return comment;

      await future;
      if (requestRef.mounted) {
        final current = state.requireValue;
        state = AsyncData(
          CommentsState._(
            comments: List.unmodifiable([
              comment,
              ...current.comments.where((item) => item.id != comment.id),
            ]),
            authorNames: Map.unmodifiable({
              ...current.authorNames,
              comment.user_id: authorName,
            }),
            isSubmitting: _pendingSubmissions > 1,
          ),
        );
      }
      return comment;
    } catch (error) {
      AppLogger.log('Error adding comment: $error');
      rethrow;
    } finally {
      _pendingSubmissions--;
      if (requestRef.mounted) _publishSubmitting();
    }
  }

  Future<String> _authorName(int authorId) async {
    try {
      final author = await _users.getUser(authorId);
      return author.name;
    } catch (_) {
      return '$a_user_type_default $authorId';
    }
  }

  void _publishSubmitting() {
    final current = state.asData?.value;
    final submitting = _pendingSubmissions > 0;
    if (current != null && current.isSubmitting != submitting) {
      state = AsyncData(current.withSubmitting(submitting));
    }
  }

  void reload() => ref.invalidateSelf();
}
