import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:small_stores_test/views/showproductcommentdata.dart';

import '../services/api_service.dart';
import 'appbar.dart';
import 'drawer.dart';
import '../models/usermodel.dart';
import '../providers/favorites_provider.dart';
import '../core/theme/style.dart';
import '../core/constants/variables.dart';

class Favorite extends ConsumerStatefulWidget {
  final User user;

  Favorite({Key? key, required this.user}) : super(key: key);

  @override
  ConsumerState<Favorite> createState() => _Favorite();
}

class _Favorite extends ConsumerState<Favorite> {
  final TextEditingController _searchController = TextEditingController();

  late final Object _routeKey;

  FavoritesRoute get _providerKey => (
    userId: widget.user.id,
    routeKey: _routeKey,
  );

  @override
  void initState() {
    super.initState();
    _routeKey = Object();
  }

  void _onSearchChanged(String query) =>
      ref.read(favoritesProvider(_providerKey).notifier).applyFilter(query);

  void _resetSearch() {
    _searchController.clear();
    _onSearchChanged('');
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // دالة إصلاح روابط الصور
  String _getImageUrl(String url) {
    if (url.isEmpty) return '${ApiService.baseUrlImg}default_product.png';

    // إذا كان الرابط يحتوي على baseUrlImg مكرر
    if (url.contains('${ApiService.baseUrlImg}${ApiService.baseUrlImg}')) {
      return url.replaceAll(
        '${ApiService.baseUrlImg}${ApiService.baseUrlImg}',
        ApiService.baseUrlImg,
      );
    }

    // إذا كان الرابط يحتوي على storage مكرر
    if (url.contains('storage/storage/')) {
      return url.replaceAll('storage/storage/', 'storage/');
    }

    // إذا كان الرابط يبدأ بـ /storage
    if (url.startsWith('/storage/')) {
      return '${ApiService.baseUrlImg}${url.substring(1)}';
    }

    // إذا كان الرابط يبدأ بـ storage/ بدون /
    if (url.startsWith('storage/')) {
      return '${ApiService.baseUrlImg}$url';
    }

    // إذا كان الرابط كاملًا
    if (url.startsWith('http')) {
      return url;
    }

    // إذا لم يكن أي من الحالات السابقة
    return '${ApiService.baseUrlImg}$url';
  }

  // دالة لتحديد عدد الأعمدة بناءً على حجم الشاشة
  int _getCrossAxisCount(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width > 1200) return 4;
    if (width > 800) return 3;
    if (width > 600) return 2;
    return 2;
  }

  @override
  Widget build(BuildContext context) {
    final favorites = ref.watch(favoritesProvider(_providerKey));
    final filteredFavorites = favorites.asData?.value.filteredItems ?? const [];
    return Scaffold(
      appBar: CustomAppBar(),
      drawer: CustomDrawer(user: widget.user),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(constraints.maxWidth > 600 ? 24.0 : 16.0),
              child: Column(
                children: [
                  // حقل البحث
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: TextFormField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        labelText: a_product_name_s,
                        suffixIcon: Icon(Icons.search),
                        filled: true,
                        fillColor: Colors.grey[200],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(32)),
                          borderSide: BorderSide(color: Colors.grey, width: 2),
                        ),
                        contentPadding: EdgeInsets.symmetric(
                          vertical: constraints.maxWidth > 600 ? 16.0 : 12.0,
                          horizontal: 16.0,
                        ),
                      ),
                      keyboardType: TextInputType.name,
                      onChanged: _onSearchChanged,
                    ),
                  ),

                  SizedBox(height: constraints.maxWidth > 600 ? 24.0 : 16.0),

                  // العنوان الرئيسي
                  Padding(
                    padding: EdgeInsets.all(
                      constraints.maxWidth > 600 ? 16.0 : 8.0,
                    ),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        a_favort_s,
                        style: style_text_titel.copyWith(
                          fontSize: constraints.maxWidth > 600 ? 24.0 : 20.0,
                        ),
                      ),
                    ),
                  ),

                  SizedBox(height: constraints.maxWidth > 600 ? 24.0 : 16.0),

                  // شبكة المنتجات المفضلة
                  Expanded(
                    child:
                        favorites.isLoading
                            ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CircularProgressIndicator(
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      color_main,
                                    ),
                                    strokeWidth: 4.0,
                                  ),
                                  SizedBox(height: 16),
                                  Text(
                                    '$a_loading_data...',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            )
                            : filteredFavorites.isEmpty
                            ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.favorite_border,
                                    size: 64,
                                    color: Colors.grey[400],
                                  ),
                                  SizedBox(height: 16),
                                  Text(
                                    _searchController.text.isEmpty
                                        ? '$a_no_favorites_message'
                                        : '$a_no_favorites_message',
                                    style: TextStyle(
                                      fontSize: 18,
                                      color: Colors.grey[600],
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  if (_searchController.text.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8.0),
                                      child: TextButton(
                                        onPressed: _resetSearch,
                                        child: Text(
                                          'إعادة تعيين البحث',
                                          style: TextStyle(color: color_main),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            )
                            : GridView.builder(
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: _getCrossAxisCount(context),
                                    crossAxisSpacing: 16,
                                    mainAxisSpacing: 16,
                                    childAspectRatio: 1.2,
                                  ),
                              itemCount: filteredFavorites.length,
                              itemBuilder: (context, index) {
                                final item = filteredFavorites[index];
                                final product = item.product;
                                final store = item.store;

                                // استخدام دالة إصلاح الصور
                                final String productImage = _getImageUrl(
                                  product.product_photo_1,
                                );

                                return GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (context) => ShowProductCommentData(
                                              product: product,
                                              user: widget.user,
                                              store: store,
                                            ),
                                      ),
                                    );
                                  },
                                  child: Card(
                                    elevation: 4,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Stack(
                                      children: [
                                        // صورة المنتج مع معالجة الأخطاء
                                        Container(
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            image: DecorationImage(
                                              image: NetworkImage(productImage),
                                              fit: BoxFit.cover,
                                              /*errorBuilder: (context, error, stackTrace) {
                                        return Container(
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(12),
                                            color: Colors.grey[300],
                                          ),
                                          child: Icon(
                                            Icons.image_not_supported,
                                            size: 50,
                                            color: Colors.grey[500],
                                          ),
                                        );
                                      },*/
                                            ),
                                          ),
                                        ),

                                        // طبقة تدرج لوني
                                        Container(
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            gradient: LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                Colors.transparent,
                                                Colors.black.withOpacity(0.7),
                                              ],
                                            ),
                                          ),
                                        ),

                                        // معلومات المنتج
                                        Padding(
                                          padding: EdgeInsets.all(12.0),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisAlignment:
                                                MainAxisAlignment.end,
                                            children: [
                                              // اسم المنتج
                                              Text(
                                                product.product_name,
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),

                                              /* // اسم المتجر
                                      Text(
                                        store.store_name,
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.9),
                                          fontSize: 14,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
*/
                                              // سعر المنتج
                                              Text(
                                                '${product.product_price} \$',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),

                                        /* // أيقونة المفضلة
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    padding: EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.9),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.favorite,
                                      color: Colors.red,
                                      size: 20,
                                    ),
                                  ),
                                ),*/
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
