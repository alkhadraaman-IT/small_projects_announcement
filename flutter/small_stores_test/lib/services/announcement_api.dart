import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../models/announcementmodel.dart';
import 'api_service.dart';

class AnnouncementApi {
  final ApiService apiService;

  AnnouncementApi({required this.apiService});

  // عرض إعلان واحد
  Future<Announcement> getAnnouncement(int id) async {
    final data = await apiService.get('announcement/view/$id');
    return Announcement.fromJson(data);
  }

  // عرض جميع الإعلانات
  Future<List<Announcement>> getAnnouncements() async {
    final data = await apiService.get('announcement/view');
    final List<dynamic> announcementsJson = data['data'];
    return announcementsJson
        .map((announcement) => Announcement.fromJson(announcement))
        .toList();
  }

  // عرض إعلانات مستخدم معين
  Future<List<Announcement>> getMyAnnouncements(int id) async {
    final response = await apiService.get('announcement/view/user/$id');
    final announcementsData = response['data'] as List;
    return announcementsData
        .map((announcement) => Announcement.fromJson(announcement))
        .toList();
  }

  // إضافة إعلان جديد (Web & Mobile)
  Future<Announcement> addAnnouncement({
    required int store_id,
    required String announcement_description,
    required String announcement_date,
    int announcement_state = 1, // رقم صحيح
    File? announcementPhotoFile, // للموبايل
    Uint8List? announcementPhotoBytes, // للويب
    String fileName = 'announcement.jpg',
  }) async {
    final fields = <String, String>{};
    final files = <String, MultipartFile>{};

    // الحقول العادية
    fields['store_id'] = store_id.toString();
    fields['announcement_description'] = announcement_description;
    fields['announcement_date'] = announcement_date;
    fields['announcement_state'] =
        announcement_state.toString(); // تحويل int إلى String

    // رفع الصورة
    if (!kIsWeb && announcementPhotoFile != null) {
      files['announcement_photo'] = await MultipartFile.fromFile(
        announcementPhotoFile.path,
      );
    } else if (kIsWeb && announcementPhotoBytes != null) {
      files['announcement_photo'] = MultipartFile.fromBytes(
        announcementPhotoBytes,
        filename: fileName,
      );
    }

    final response = await apiService.request(
      'POST',
      'announcement/add',
      data: FormData.fromMap({...fields, ...files}),
    );
    final respStr = response.data ?? '';

    if (response.statusCode == 200 || response.statusCode == 201) {
      final Map<String, dynamic> jsonResponse = jsonDecode(respStr);
      return Announcement.fromJson(jsonResponse['data']);
    } else {
      throw Exception('فشل رفع الإعلان: ${response.statusCode}, $respStr');
    }
  }

  // تعديل إعلان (Web & Mobile)
  Future<Announcement> updateAnnouncement({
    required int id,
    required int store_id,
    required String announcement_description,
    required String announcement_date,
    int announcement_state = 1, // رقم صحيح
    File? announcementPhotoFile, // للموبايل
    Uint8List? announcementPhotoBytes, // للويب
    String fileName = 'announcement.jpg',
  }) async {
    final fields = <String, String>{};
    final files = <String, MultipartFile>{};

    fields['_method'] = 'PATCH';

    // الحقول العادية
    fields['store_id'] = store_id.toString();
    fields['announcement_description'] = announcement_description;
    fields['announcement_date'] = announcement_date;
    fields['announcement_state'] =
        announcement_state.toString(); // تحويل int إلى String

    // رفع الصورة إذا موجودة
    if (!kIsWeb && announcementPhotoFile != null) {
      files['announcement_photo'] = await MultipartFile.fromFile(
        announcementPhotoFile.path,
      );
    }

    if (kIsWeb && announcementPhotoBytes != null) {
      // تحويل List<int> إلى Uint8List إذا كانت لديك قائمة من الأرقام
      final Uint8List bytes =
          announcementPhotoBytes is Uint8List
              ? announcementPhotoBytes
              : Uint8List.fromList(announcementPhotoBytes);
      files['announcement_photo'] = MultipartFile.fromBytes(
        bytes,
        filename: fileName,
      );
    }

    final response = await apiService.request(
      'POST',
      'announcement/update/$id',
      data: FormData.fromMap({...fields, ...files}),
    );
    final respStr = response.data ?? '';

    if (response.statusCode == 200) {
      final Map<String, dynamic> jsonResponse = jsonDecode(respStr);
      return Announcement.fromJson(jsonResponse['data']);
    } else {
      throw Exception('فشل تعديل الإعلان: ${response.statusCode}, $respStr');
    }
  }

  // حذف إعلان (تغيير الحالة فقط)
  Future<void> deleteAnnouncement(int id) async {
    await apiService.patch('announcement/delete/$id', {'state': 0});
  }
}
