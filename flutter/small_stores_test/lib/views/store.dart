import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import 'package:small_stores_test/views/editstore.dart';
import 'addannouncement.dart';
import '../services/api_service.dart';
import '../models/storemodel.dart';
import '../models/usermodel.dart';
import '../providers/store_provider.dart';
import '../core/constants/variables.dart';
import '../core/theme/style.dart';
class Store extends ConsumerStatefulWidget {
  final int store_id;
  final User user;

  const Store({Key? key, required this.store_id, required this.user})
    : super(key: key);

  @override
  ConsumerState<Store> createState() => _Store();
}

class _Store extends ConsumerState<Store> {
  final _instanceKey = Object();
  bool showOptions = false;

  StoreInstance get _instance => (
    userId: widget.user.id,
    storeId: widget.store_id,
    instanceKey: _instanceKey,
  );

  // تأكيد الحذف بخطوتين
  Future<void> _showDeleteConfirmation(BuildContext context) async {
    final firstConfirm = await showDialog<bool>(
      context: context,
      builder:
          (_) => AlertDialog(
            title: Text(a_confirm_delete_l, style: style_text_titel),
            content: Text(a_delete_store_question),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  a_cancel,
                  style: style_text_button_normal_2(color_Secondary),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(a_yes, style: style_text_button_normal_red),
              ),
            ],
          ),
    );

    if (firstConfirm == true && context.mounted) {
      final finalConfirm = await showDialog<bool>(
        context: context,
        builder:
            (_) => AlertDialog(
              title: Text(a_confirm_end_l, style: style_text_titel),
              content: Text(a_delete_store_final_warning),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(
                    a_cancel,
                    style: style_text_button_normal_2(color_Secondary),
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

      if (finalConfirm == true && mounted) {
        _deleteStore();
      }
    }
  }

  // حذف المتجر
  Future<void> _deleteStore() async {
    try {
      await ref.read(storeProvider(_instance).notifier).deleteStore();
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(SnackBar(content: Text(a_store_deleted_success)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$a_store_delete_failed : $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final instance = _instance;
    final store = ref.watch(storeProvider(instance)).asData?.value.store;
    return Scaffold(
      body: StoreBody(store_id: widget.store_id, storeInstance: instance),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (store != null && showOptions) ...[
            // زر التعديل
            FloatingActionButton(
              //heroTag: "editStoreBtn",
              onPressed: () async {
                setState(() => showOptions = false);
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EditStore(store: store, user: widget.user),
                  ),
                );
                if (!mounted) return;
                ref.invalidate(storeProvider(instance));
              },
              backgroundColor: Colors.white,
              child: Icon(Icons.edit, color: color_main),
            ),
            SizedBox(height: 10),

            // زر الإعلان
            FloatingActionButton(
              //heroTag: "addAnnouncementBtn",
              onPressed: () {
                setState(() => showOptions = false);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (_) => AddAnnouncement(
                          user: widget.user,
                          store_id: widget.store_id,
                        ),
                  ),
                );
              },
              backgroundColor: Colors.white,
              child: Icon(Icons.campaign, color: color_main),
            ),
            SizedBox(height: 10),

            // زر الحذف
            FloatingActionButton(
              //heroTag: "deleteStoreBtn",
              onPressed: () {
                setState(() => showOptions = false);
                _showDeleteConfirmation(context);
              },
              backgroundColor: Colors.white,
              child: Icon(Icons.delete, color: Colors.red),
            ),
            SizedBox(height: 10),
          ],

          // زر المزيد
          FloatingActionButton(
            //heroTag: "moreOptionsBtn",
            onPressed: () {
              setState(() {
                showOptions = !showOptions;
              });
            },
            backgroundColor: color_main,
            child: Icon(Icons.more_vert, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class StoreBody extends ConsumerStatefulWidget {
  final int store_id;
  final ValueChanged<StoreModel>? onStoreLoaded;
  final StoreInstance? storeInstance;

  const StoreBody({
    super.key,
    required this.store_id,
    this.onStoreLoaded,
    this.storeInstance,
  });

  @override
  ConsumerState<StoreBody> createState() => _StoreBody();
}

class _StoreBody extends ConsumerState<StoreBody> {
  final _instanceKey = Object();

  void shareStore(String storeName) {
    final String shareLink =
        "${ApiService.ip_server}/store-share?id=${widget.store_id}";
    final String message =
        'شاهد هذا المتجر المميز: $storeName\n'
        'لمشاهدة التفاصيل وحفظه في المفضلة، حمل تطبيقنا الآن!\n'
        '$shareLink';
    Share.share(message);
  }

  String _getImageUrl(String url) {
    if (url.isEmpty) return '';
    if (!url.startsWith('http')) {
      // إذا الرابط نسبي، نضيف baseUrlImg
      return ApiService.baseUrlImg + url.split('/storage/').last;
    }
    return url;
  }

  @override
  Widget build(BuildContext context) {
    final instance =
        widget.storeInstance ??
        (userId: null, storeId: widget.store_id, instanceKey: _instanceKey);
    final provider = storeProvider(instance);
    if (widget.onStoreLoaded != null) {
      ref.listen(provider, (_, next) {
        final store = next.asData?.value.store;
        if (store != null) widget.onStoreLoaded?.call(store);
      });
    }
    final detail = ref.watch(provider);
    if (detail.isLoading)
      return const Center(child: CircularProgressIndicator());
    final data = detail.asData?.value;
    final error = data?.error;
    if (error != null) return Center(child: Text(error));
    final store = data?.store;
    if (store == null) return const SizedBox.shrink();

    final String shareUrl_data_store =
        '${ApiService.ip_server}/store-share?id=${widget.store_id}';

    final className = data?.className ?? '';

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: Alignment.center,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  ClipOval(
                    child: Image.network(
                      _getImageUrl(store.store_photo),
                      height: 160,
                      width: 160,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return SizedBox(
                          height: 160,
                          width: 160,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(Icons.store, size: 80, color: Colors.grey);
                      },
                    ),
                  ),
                  Positioned(
                    top: 20,
                    left: 24,
                    child: GestureDetector(
                      onTap: () {
                        shareStore(store.store_name);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.share, color: Colors.white, size: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.store, color: color_main, size: 24),
                SizedBox(width: 10),
                Text(
                  // '${a_store_name_s}:'
                  ' ${store.store_name}',
                  style: style_text_normal,
                ),
              ],
            ),
            SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.place, color: color_main, size: 24),
                SizedBox(width: 10),
                Text('${a_store_plane_s}:', style: style_text_normal),
              ],
            ),
            Text('    ${store.store_place}', style: style_text_normal),
            SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.phone, color: color_main, size: 24),
                SizedBox(width: 10),
                Text(
                  '${a_store_phone_s}: ${store.store_phone}',
                  style: style_text_normal,
                ),
              ],
            ),
            SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.type_specimen, color: color_main, size: 24),
                SizedBox(width: 10),
                Text(
                  '${a_store_class_s}: $className',
                  style: style_text_normal,
                ),
              ],
            ),
            SizedBox(height: 16),
            Text(
              '${a_store_note_s}:',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
            SizedBox(height: 8),
            Text(
              //'${a_store_note_s}:'
              ' ${store.store_description}',
              style: style_text_normal,
            ),
            SizedBox(height: 32), // زيادة المسافة قبل الـ QR
            // QR في المنتصف
            Center(
              child: Column(
                children: [
                  QrImageView(
                    data: shareUrl_data_store,
                    version: QrVersions.auto,
                    size: 160.0,
                    backgroundColor: Colors.white,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'QR Code للمتجر',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[700],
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
