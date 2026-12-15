import '../models/commentsmodel.dart';
import 'api_service.dart';

class CommentService {
  final ApiService apiService;
  CommentService({required this.apiService});

  // جلب التعليقات
  Future<List<CommentModel>> fetchComments(int productId) async {
    final response = await apiService.get('comments/view/$productId');
    final Object? commentsData;
    if (response is List) {
      commentsData = response;
    } else {
      commentsData = response is Map ? response['data'] : null;
    }
    if (commentsData is! List) {
      throw const FormatException('Expected a list of comments');
    }
    return commentsData.map((json) {
      if (json is! Map<String, dynamic>) {
        throw const FormatException('Expected a comment object');
      }
      return CommentModel.fromJson(json);
    }).toList();
  }

  // إضافة تعليق جديد
  Future<CommentModel> addComment(
    int productId,
    int user_id,
    String text,
  ) async {
    final response = await apiService.post('comments/add', {
      'product_id': productId,
      'user_id': user_id,
      'comment_text': text,
    });

    final data = response is Map ? response['data'] : null;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Expected a new comment object under data');
    }
    return CommentModel.fromJson(data);
  }
}
