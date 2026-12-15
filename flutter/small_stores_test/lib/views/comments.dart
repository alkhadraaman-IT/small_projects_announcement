import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:small_stores_test/core/constants/variables.dart';
import '../providers/comments_provider.dart';
import '../core/theme/style.dart';

class CommentsPage extends ConsumerStatefulWidget {
  final int product_id;
  // TODO Phase 3: read user_id from authProvider instead of constructor.
  final int user_id; // ID المستخدم الحالي لإرسال التعليق

  const CommentsPage({
    Key? key,
    required this.product_id,
    required this.user_id,
  }) : super(key: key);

  @override
  ConsumerState<CommentsPage> createState() => _CommentsPageState();
}

class _CommentsPageState extends ConsumerState<CommentsPage> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  late final Object _instanceKey;

  CommentsInstance get _commentsInstance => (
    productId: widget.product_id,
    userId: widget.user_id,
    instanceKey: _instanceKey,
  );

  @override
  void initState() {
    super.initState();
    _instanceKey = Object();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendComment(String text) async {
    if (text.trim().isEmpty) return;

    try {
      await ref
          .read(commentsProvider(_commentsInstance).notifier)
          .addComment(text);
      if (!mounted) return;
      _controller.clear();
      _scrollToTop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(a_error_occurred)));
    }
  }

  void _scrollToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final commentsState = ref.watch(commentsProvider(_commentsInstance));
    final data = commentsState.asData?.value;
    final comments = data?.comments ?? const [];
    final error = data?.error;
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child:
                commentsState.isLoading
                    ? Center(child: CircularProgressIndicator())
                    : error != null
                    ? Center(child: Text(error))
                    : comments.isEmpty
                    ? Center(child: Text(comment_no))
                    : ListView.builder(
                      reverse: true,
                      controller: _scrollController,
                      itemCount: comments.length,
                      itemBuilder: (context, index) {
                        final comment = comments[index];
                        final username =
                            data?.authorNames[comment.user_id] ??
                            '$a_user_type_default ${comment.user_id}';
                        return CommentWidget(
                          username: username,
                          comment: comment.comment_text,
                        );
                      },
                    ),
          ),
          Padding(
            padding: EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      hintText: comment_you,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => _sendComment(_controller.text),
                  style: styleButton(color_main),
                  child: Icon(Icons.send, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CommentWidget extends StatelessWidget {
  final String username;
  final String comment;

  const CommentWidget({Key? key, required this.username, required this.comment})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color_main, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(username, style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          SizedBox(height: 4),
          Text(comment, style: TextStyle(color: Colors.black87)),
        ],
      ),
    );
  }
}
