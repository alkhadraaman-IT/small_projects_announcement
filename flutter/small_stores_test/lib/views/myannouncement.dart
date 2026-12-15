import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:small_stores_test/views/showmystoredata.dart';
import 'package:small_stores_test/core/constants/variables.dart';
import '../services/api_service.dart';
import 'editannouncement.dart';
import '../models/announcementmodel.dart';
import '../models/usermodel.dart';
import '../providers/announcement_provider.dart';
import '../providers/myannouncement_provider.dart';
import '../core/theme/style.dart';
class MyAnnouncement extends ConsumerStatefulWidget {
  final User user;

  const MyAnnouncement({Key? key, required this.user}) : super(key: key);

  @override
  ConsumerState<MyAnnouncement> createState() => _MyAnnouncementState();
}

class _MyAnnouncementState extends ConsumerState<MyAnnouncement> {
  final _searchController = TextEditingController();
  final _instanceKey = Object();
  DateTime? _startDate;
  DateTime? _endDate;

  AnnouncementInstance get _instance => (
    userId: widget.user.id,
    instanceKey: _instanceKey,
  );

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_applySearch);
  }

  @override
  void dispose() {
    _searchController.removeListener(_applySearch);
    _searchController.dispose();
    super.dispose();
  }

  void _applySearch() {
    ref
        .read(myAnnouncementProvider(_instance).notifier)
        .applyFilters(_searchController.text, start: _startDate, end: _endDate);
  }

  void _clearDateFilter() {
    setState(() {
      _startDate = null;
      _endDate = null;
    });
    _applySearch();
  }

  Future<void> _deleteAnnouncement(int id) async {
    try {
      await ref
          .read(myAnnouncementProvider(_instance).notifier)
          .deleteAnnouncement(id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(a_announcement_deleted_success)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$a_announcement_delete_failed: $e')),
      );
    }
  }

  Future<void> _showDeleteConfirmation(Announcement item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(a_delete_announcement_confirm, style: style_text_titel),
            content: Text(
              a_delete_announcement_question,
              style: style_text_normal,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  a_cancel,
                  style: style_text_button_normal(color_main),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(
                  a_confirm_delete_l,
                  style: style_text_button_normal_red,
                ),
              ),
            ],
          ),
    );

    if (confirm == true && mounted) {
      await _deleteAnnouncement(item.id);
    }
  }

  // دالة لاختيار نطاق التاريخ مع الحفاظ على الشكل البسيط
  Future<void> _pickDateRange() async {
    // أولاً: اختيار تاريخ البداية
    DateTime? start = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: color_main,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
            dialogBackgroundColor: Colors.white,
          ),
          child: child!,
        );
      },
    );

    if (start == null || !mounted) return;

    // عرض رسالة تأكيد لتاريخ البداية
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                '$a_start_date_selected: ${start.year}/${start.month}/${start.day}',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
    );

    // انتظار قليل لرؤية الرسالة
    await Future.delayed(Duration(milliseconds: 500));
    if (!mounted) return;

    // ثانياً: اختيار تاريخ النهاية - نستخدم تاريخ البداية كتاريخ ابتدائي
    DateTime? end = await showDatePicker(
      context: context,
      initialDate: start, // هنا التغيير: نستخدم تاريخ البداية بدلاً من _endDate
      firstDate: start,
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: color_main,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
            dialogBackgroundColor: Colors.white,
          ),
          child: child!,
        );
      },
    );

    if (end != null && mounted) {
      // عرض رسالة تأكيد لتاريخ النهاية
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$a_end_date_selected: ${end.year}/${end.month}/${end.day}',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );

      // عرض رسالة تأكيد نهائية للنطاق الكامل
      await Future.delayed(Duration(milliseconds: 500));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.date_range, color: Colors.white),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$a_date_range_confirmation',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: color_main,
          duration: Duration(seconds: 3),
        ),
      );

      setState(() {
        _startDate = start;
        _endDate = end;
      });
      _applySearch();
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(myAnnouncementProvider(_instance));
    final data = result.asData?.value;
    final announcements = data?.filteredAnnouncements ?? const [];
    final error = data?.error;

    final screenWidth = MediaQuery.of(context).size.width;
    final crossAxisCount = screenWidth > 1200 ? 2 : 1;

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      labelText: a_search_announcement_hint,
                      suffixIcon: Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.grey[200],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(32)),
                        borderSide: BorderSide(color: Colors.grey, width: 2),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 8),
                // زر التقويم مع أيقونة النطاق الزمني
                Container(
                  decoration: BoxDecoration(
                    color: color_main,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: IconButton(
                    icon: Icon(
                      Icons.calendar_today,
                      color: Colors.white,
                      size: 24,
                    ),
                    tooltip:
                        _startDate == null
                            ? a_choose_date_range
                            : a_clear_filter,
                    onPressed: () {
                      if (_startDate == null) {
                        _pickDateRange(); // يفتح اختيار النطاق
                      } else {
                        _clearDateFilter(); // يمسح الفلترة
                      }
                    },
                  ),
                ),
              ],
            ),

            SizedBox(height: 16),
            Text(
              a_my_announcements_title,
              style: style_text_titel,
              textAlign: TextAlign.right,
            ),
            SizedBox(height: 16),
            // عرض النطاق أسفل كلمة إعلاناتي - بالشكل البسيط
            if (_startDate != null && _endDate != null)
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color_main.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: color_main),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.date_range, color: color_main, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              a_selected_date_range,
                              style: style_text_normal.copyWith(
                                color: color_main,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.play_arrow,
                                  color: color_main,
                                  size: 16,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  '${_startDate!.year}/${_startDate!.month}/${_startDate!.day}',
                                  style: style_text_normal.copyWith(
                                    fontSize: 12,
                                    color: color_main,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                Icon(Icons.stop, color: color_main, size: 16),
                                SizedBox(width: 4),
                                Text(
                                  '${_endDate!.year}/${_endDate!.month}/${_endDate!.day}',
                                  style: style_text_normal.copyWith(
                                    fontSize: 12,
                                    color: color_main,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: _clearDateFilter,
                        child: Icon(Icons.close, color: color_main, size: 20),
                      ),
                    ],
                  ),
                ),
              ),

            SizedBox(height: 16),
            Expanded(
              child:
                  result.isLoading
                      ? Center(child: CircularProgressIndicator())
                      : error != null
                      ? Center(child: Text(error))
                      : announcements.isEmpty
                      ? Center(child: Text(a_no_announcements))
                      : GridView.builder(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 2.8,
                        ),
                        itemCount: announcements.length,
                        itemBuilder: (context, index) {
                          final item = announcements[index];
                          final store = data?.stores[item.store_id];

                          // إصلاح رابط صورة الإعلان
                          String fixedImageUrl = item.announcement_photo;
                          if (fixedImageUrl.contains(
                            'http://127.0.0.1:8000/storage/http://127.0.0.1:8000/storage/',
                          )) {
                            fixedImageUrl = fixedImageUrl.replaceAll(
                              'http://127.0.0.1:8000/storage/http://127.0.0.1:8000/storage/',
                              ApiService.baseUrlImg,
                            );
                          } else if (fixedImageUrl.contains(
                            'http://127.0.0.1:8000/storage/',
                          )) {
                            fixedImageUrl = fixedImageUrl.replaceFirst(
                              'http://127.0.0.1:8000/storage/',
                              ApiService.baseUrlImg,
                            );
                          }

                          // صورة المتجر
                          ImageProvider storeImage;
                          if (store != null && store.store_photo.isNotEmpty) {
                            storeImage = NetworkImage(
                              store.store_photo.replaceFirst(
                                'http://127.0.0.1:8000/storage/',
                                ApiService.baseUrlImg,
                              ),
                            );
                          } else {
                            storeImage = AssetImage('assets/images/logo.png');
                          }

                          return Card(
                            margin: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Stack(
                              children: [
                                // صورة الإعلان
                                Container(
                                  width: double.infinity,
                                  height: double.infinity,
                                  decoration: BoxDecoration(
                                    image: DecorationImage(
                                      image: NetworkImage(fixedImageUrl),
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),

                                // تدرج أسفل الإعلان
                                Align(
                                  alignment: Alignment.bottomCenter,
                                  child: Container(
                                    height: 150,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.transparent,
                                          Colors.black.withOpacity(0.9),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),

                                // أيقونة الخيارات أعلى يسار
                                Positioned(
                                  top: 8,
                                  left: 8,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(
                                        0.5,
                                      ), // خلفية شبه شفافة
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: PopupMenuButton<String>(
                                      icon: Icon(
                                        Icons.more_vert,
                                        color: Colors.white,
                                      ),
                                      onSelected: (value) {
                                        if (value == 'edit') {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder:
                                                  (_) => EditAnnouncement(
                                                    announcement: item,
                                                    user: widget.user,
                                                  ),
                                            ),
                                          );
                                        } else if (value == 'delete') {
                                          _showDeleteConfirmation(item);
                                        }
                                      },
                                      itemBuilder:
                                          (context) => [
                                            PopupMenuItem(
                                              value: 'edit',
                                              child: Text(
                                                '$a_edit_option',
                                                style: style_text_normal,
                                              ),
                                            ),
                                            PopupMenuItem(
                                              value: 'delete',
                                              child: Text(
                                                '$a_delete_option',
                                                style:
                                                    style_text_button_normal_red,
                                              ),
                                            ),
                                          ],
                                    ),
                                  ),
                                ),
                                // معلومات أسفل الإعلان
                                Positioned(
                                  bottom: 12,
                                  left: 12,
                                  right: 12,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          GestureDetector(
                                            onTap: () {
                                              if (store != null) {
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder:
                                                        (_) => ShowMyStoreData(
                                                          store: store,
                                                          user: widget.user,
                                                        ),
                                                  ),
                                                );
                                              }
                                            },
                                            child: Tooltip(
                                              message: a_view_store_tooltip,
                                              child: CircleAvatar(
                                                backgroundImage: storeImage,
                                                radius: 16,
                                              ),
                                            ),
                                          ),
                                          SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              store?.store_name ??
                                                  '$a_store_not_found ${item.store_id}',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 8),
                                      Text(
                                        item.announcement_description,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                        ),
                                        textAlign: TextAlign.right,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        item.announcement_date,
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                        textAlign: TextAlign.right,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
            ),
          ],
        ),
      ),
    );
  }
}
