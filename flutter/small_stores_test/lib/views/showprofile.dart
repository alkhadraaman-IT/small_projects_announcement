import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:small_stores_test/views/statistics.dart';

import 'appbar.dart';
import 'drawer.dart';
import '../models/usermodel.dart';
import 'product.dart';
import 'profile.dart';
import '../providers/profile_provider.dart';
import '../core/theme/style.dart';import '../core/constants/variables.dart';

class ShowProfile extends ConsumerStatefulWidget {
  final User user;

  const ShowProfile({Key? key, required this.user}) : super(key: key);

  @override
  ConsumerState<ShowProfile> createState() => _ShowProfile();
}

class _ShowProfile extends ConsumerState<ShowProfile> {
  late final Object _instanceKey;

  ProfileInstance get _profileInstance => (
    userId: widget.user.id,
    instanceKey: _instanceKey,
  );

  @override
  void initState() {
    super.initState();
    _instanceKey = Object();
  }

  // دالة لعرض تأكيد الحذف بخطوتين
  Future<void> _showDeleteConfirmation(BuildContext context) async {
    // الخطوة الأولى: تأكيد الحذف
    bool? firstConfirm = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(a_confirm_delete_l, style: style_text_titel),
            content: Text(a_delete_user_question, style: style_text_normal),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(
                  a_cancel,
                  style: style_text_button_normal_2(color_Secondary),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(a_yes, style: style_text_button_normal_red),
              ),
            ],
          ),
    );

    if (firstConfirm == true && context.mounted) {
      // الخطوة الثانية: التأكيد النهائي
      bool? finalConfirm = await showDialog<bool>(
        context: context,
        builder:
            (ctx) => AlertDialog(
              title: Text(a_final_confirm_title, style: style_text_titel),
              content: Text(
                a_delete_user_final_warning,
                style: style_text_normal,
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: Text(
                    a_cancel,
                    style: style_text_button_normal_2(color_Secondary),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: Text(
                    a_confirm_delete_l,
                    style: style_text_button_normal_red,
                  ),
                ),
              ],
            ),
      );

      if (finalConfirm == true && mounted) {
        _deleteUser();
      }
    }
  }

  // دالة حذف المستخدم
  Future<void> _deleteUser() async {
    try {
      await ref
          .read(profileProvider(_profileInstance).notifier)
          .deleteUser(widget.user.id);
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(a_user_deleted_success)));

      Navigator.pop(context); // الرجوع بعد الحذف
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$a_user_delete_failed : $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ProfileBody(
        user_id: widget.user.id,
        profileInstance: _profileInstance,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showDeleteConfirmation(context),
        child: Icon(Icons.delete, color: Colors.white),
        backgroundColor: color_main,
      ),
    );
  }
}
