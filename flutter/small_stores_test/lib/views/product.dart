import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show Uint8List, kIsWeb;
import 'package:share_plus/share_plus.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:small_stores_test/views/editproduct.dart';
import 'package:small_stores_test/views/showstoredata.dart';
import '../services/api_service.dart';
import '../services/store_api.dart';
import 'appbar.dart';
import 'drawer.dart';
import '../models/usermodel.dart';
import '../providers/product_provider.dart';
import 'store.dart';
import '../core/theme/style.dart';import '../core/constants/variables.dart';

class Product extends ConsumerStatefulWidget {
  final int product_id;
  final int class_id;
  final User user;

  const Product({
    Key? key,
    required this.product_id,
    required this.user,
    required this.class_id,
  }) : super(key: key);

  @override
  ConsumerState<Product> createState() => _Product();
}

class _Product extends ConsumerState<Product> {
  late final Object _instanceKey;
  bool showOptions = false;

  ProductInstance get _productInstance => (
    userId: widget.user.id,
    productId: widget.product_id,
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
    bool firstConfirm = await showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            title: Text('$a_confirm_delete_l', style: style_text_titel),
            content: Text('$delete_product_q_l'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  '$a_cancel',
                  style: style_text_button_normal_2(color_Secondary),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text('$a_yes', style: style_text_button_normal_red),
              ),
            ],
          ),
    );

    if (firstConfirm == true && context.mounted) {
      // الخطوة الثانية: التأكيد النهائي
      bool finalConfirm = await showDialog(
        context: context,
        builder:
            (_) => AlertDialog(
              title: Text('$a_confirm_end_l', style: style_text_titel),
              content: Text('$delete_product_end_l'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(
                    '$a_cancel',
                    style: style_text_button_normal_2(color_Secondary),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(
                    '$a_confirm',
                    style: style_text_button_normal_red,
                  ),
                ),
              ],
            ),
      );

      if (finalConfirm == true && mounted) {
        _deleteProduct();
      }
    }
  }

  // دالة حذف المنتج
  Future<void> _deleteProduct() async {
    try {
      await ref
          .read(productProvider(_productInstance).notifier)
          .deleteProduct();
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(SnackBar(content: Text('$delete_product_m')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$error_delete_product_m: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final instance = _productInstance;
    final detail = ref.watch(productProvider(instance));
    final product = detail.asData?.value.product;
    return Scaffold(
      //appBar: CustomAppBar(),
      drawer: CustomDrawer(user: widget.user),
      body:
          detail.isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                child: Center(
                  child: ProductBody(
                    product_id: widget.product_id,
                    productInstance: instance,
                    canEditAvailability: true,
                    user: widget.user,
                  ),
                ),
              ),

      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (product != null && showOptions) ...[
            FloatingActionButton(
              //heroTag: "editBtn",
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (context) => EditProduct(
                          product: product,
                          user: widget.user,
                          class_id: widget.class_id,
                        ),
                  ),
                );
                if (!mounted) return;
                ref.invalidate(productProvider(instance));
              },
              backgroundColor: Colors.white,
              child: Icon(Icons.edit, color: color_main),
            ),
            SizedBox(height: 10),

            FloatingActionButton(
              //heroTag: "deleteBtn",
              onPressed: () {
                setState(() {
                  showOptions = false;
                });
                _showDeleteConfirmation(context);
              },
              backgroundColor: Colors.white,
              child: Icon(Icons.delete, color: Colors.red),
            ),
            SizedBox(height: 10),
          ],

          FloatingActionButton(
            //heroTag: "moreBtn",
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

class ProductBody extends ConsumerStatefulWidget {
  final int product_id;
  final bool canEditAvailability;
  final User user;
  final ProductInstance? productInstance;

  const ProductBody({
    super.key,
    required this.product_id,
    this.canEditAvailability = false,
    required this.user,
    this.productInstance,
  });

  @override
  ConsumerState<ProductBody> createState() => _ProductBody();
}

class _ProductBody extends ConsumerState<ProductBody> {
  late final Object _instanceKey;

  @override
  void initState() {
    super.initState();
    _instanceKey = Object();
  }

  String _getImageUrl(String url) {
    if (url.isEmpty) return '';

    if (url.contains('storage/')) {
      if (url.startsWith('http')) {
        return url;
      } else {
        String cleanUrl = url.startsWith('/') ? url.substring(1) : url;
        return '${ApiService.baseUrl}/storage/$cleanUrl';
      }
    }

    return url;
  }

  void shareProduct(int productId, String productName) {
    // 2. دمج رابط صفحة الهبوط مع ID المنتج
    final String shareLink =
        "${ApiService.ip_server}/product-share?id=${widget.product_id}";

    final String message =
        'شاهد هذا المنتج المميز: $productName\n'
        'لمشاهدة التفاصيل وحفظه في المفضلة، حمل تطبيقنا الآن!\n'
        '$shareLink'; // هذا هو الرابط الذي سيتم مشاركته

    Share.share(message); // استخدام حزمة share_plus
  }

  Future<void> _updateAvailability(
    ProductInstance instance,
    bool newValue,
  ) async {
    final ok = await ref
        .read(productProvider(instance).notifier)
        .toggleAvailability(newValue);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (newValue ? product_activated_m : product_activated_no_m)
              : error_update_data_m,
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final instance =
        widget.productInstance ??
        (
          userId: widget.user.id,
          productId: widget.product_id,
          instanceKey: _instanceKey,
        );
    final detail = ref.watch(productProvider(instance));
    if (detail.isLoading) return Center(child: CircularProgressIndicator());

    final data = detail.asData?.value;
    final error = data?.error;
    if (error != null) return Center(child: Text(error));

    final product = data?.product;
    if (data == null || product == null) return const SizedBox.shrink();
    final storePhoto = data.storePhoto ?? '';

    final String shareUrl_data_product =
        "${ApiService.ip_server}/product-share?id=${widget.product_id}";

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // صورة المنتج
            Stack(
              children: [
                // 1. صورة المنتج (الطبقة السفلية)
                Container(
                  width: double.infinity,
                  height: 300,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    image: DecorationImage(
                      image: NetworkImage(
                        _getImageUrl(product.product_photo_1),
                      ),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),

                // 2. زر المشاركة (الطبقة العلوية)
                Positioned(
                  top: 10, // بعد عن الحافة العلوية
                  // يفضل وضعها على الحافة المعاكسة للغة (اليمين للإنجليزية، اليسار للعربية)
                  // هنا سنضعها على اليمين (نهاية الـ Stack)
                  left: 10,
                  child: GestureDetector(
                    onTap: () {
                      shareProduct(product.id, product.product_name);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8.0),
                      // خلفية شبه شفافة
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(
                          0.4,
                        ), // أسود شفاف بنسبة 40%
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.share, color: Colors.white, size: 24),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            // اسم المنتج والسعر
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    product.product_name,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[800],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '${product.product_price} \$',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: color_main,
                  ),
                ),
              ],
            ),
            SizedBox(height: 20),

            // معلومات المتجر
            GestureDetector(
              onTap: () async {
                try {
                  final storeApi = StoreApi(
                    apiService: ApiService(client: http.Client()),
                  );
                  final store = await storeApi.getStore(product.store_id);

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (context) =>
                              ShowStoreData(store: store, user: widget.user),
                    ),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$error_store_loading_data_m')),
                  );
                }
              },
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundImage:
                        storePhoto.isNotEmpty
                            ? NetworkImage(_getImageUrl(storePhoto))
                            : AssetImage("assets/default_store.png")
                                as ImageProvider,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      data.storeName ?? '',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey[700],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16),

            // عدد المعجبين
            Row(
              children: [
                Icon(Icons.favorite, color: Colors.red, size: 24),
                SizedBox(width: 10),
                Text(
                  '$a_likes_count: ${data.likesCount}',
                  style: TextStyle(fontSize: 18, color: Colors.grey[700]),
                ),
              ],
            ),

            SizedBox(height: 16),

            // نوع المنتج
            Row(
              children: [
                Icon(Icons.category, color: color_main, size: 24),
                SizedBox(width: 10),
                Text(
                  '$a_product_type_s: ${data.typeName ?? ''}',
                  style: TextStyle(fontSize: 18, color: Colors.grey[700]),
                ),
              ],
            ),
            SizedBox(height: 20),

            // وصف المنتج
            Text(
              '$a_product_note_s:',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
            SizedBox(height: 8),
            Text(
              product.product_description,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
                height: 1.5,
              ),
              textAlign: TextAlign.justify,
            ),
            SizedBox(height: 20),

            // حالة التوفر
            Row(
              children: [
                Icon(
                  data.productAvailable ? Icons.check_circle : Icons.cancel,
                  color: data.productAvailable ? Colors.green : Colors.red,
                  size: 24,
                ),
                SizedBox(width: 10),
                Text(
                  '$availability_status:',
                  style: TextStyle(fontSize: 18, color: Colors.grey[800]),
                ),
                SizedBox(width: 8),
                Text(
                  data.productAvailable ? "$a_available" : "$a_not_available",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: data.productAvailable ? Colors.green : Colors.red,
                  ),
                ),
                if (widget.canEditAvailability) ...[
                  SizedBox(width: 16),
                  Switch(
                    value: data.productAvailable,
                    onChanged: (value) => _updateAvailability(instance, value),
                    activeColor: color_main,
                  ),
                ],
              ],
            ),
            SizedBox(height: 32), // زيادة المسافة قبل الـ QR
            // QR في المنتصف
            Center(
              child: Column(
                children: [
                  QrImageView(
                    data: shareUrl_data_product,
                    version: QrVersions.auto,
                    size: 160.0,
                    backgroundColor: Colors.white,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'QR Code للمنتج',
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
