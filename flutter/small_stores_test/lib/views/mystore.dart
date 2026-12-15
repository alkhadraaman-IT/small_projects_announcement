import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:small_stores_test/views/addstore.dart';

import '../services/api_service.dart';
import '../models/usermodel.dart';
import '../providers/mystore_provider.dart';
import 'showmystoredata.dart';
import '../core/theme/style.dart';import '../core/constants/variables.dart';

class MyStore extends StatefulWidget {
  final User user;

  const MyStore({Key? key, required this.user}) : super(key: key);

  @override
  _MyStore createState() => _MyStore();
}

class _MyStore extends State<MyStore> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MyStoreBody(user: widget.user), // ✅ مرر الـ user_id
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddStore(user: widget.user),
            ),
          );
        },
        child: Icon(
          Icons.add,
          color: Colors.white,
        ), // أو أيقونة أخرى مثل Icons.edit
        backgroundColor: color_main, // لون الزر (اختياري)
      ),
    );
  }
}

class MyStoreBody extends ConsumerStatefulWidget {
  final User user;
  final bool page_view; // المتغير الجديد للتحكم في العرض

  const MyStoreBody({Key? key, required this.user, this.page_view = true})
    : super(key: key);

  @override
  ConsumerState<MyStoreBody> createState() => _MyStoreBody();
}

class _MyStoreBody extends ConsumerState<MyStoreBody> {
  final _searchController = TextEditingController();
  final _instanceKey = Object();

  MyStoreInstance get _instance => (
    userId: widget.user.id,
    instanceKey: _instanceKey,
  );

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_filterStores);
  }

  void _filterStores() => ref
      .read(myStoreProvider(_instance).notifier)
      .filterStores(_searchController.text);

  @override
  void dispose() {
    _searchController.removeListener(_filterStores);
    _searchController.dispose();
    super.dispose();
  }

  String _getImageUrl(String url) {
    if (url.isEmpty) return '';
    if (!url.startsWith('http')) {
      // إذا الرابط نسبي، نضيف الـ baseUrlImg
      return ApiService.baseUrlImg + url.split('/storage/').last;
    }
    return url;
  }

  @override
  Widget build(BuildContext context) {
    final stores = ref.watch(myStoreProvider(_instance));
    final data = stores.asData?.value;
    final filteredStores = data?.filteredStores ?? const [];
    final error = data?.error;

    // تحديد عدد الأعمدة بناءً على عرض الشاشة
    final screenWidth = MediaQuery.of(context).size.width;
    final crossAxisCount = screenWidth > 1200 ? 4 : (screenWidth > 800 ? 3 : 2);

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              // حقل البحث
              TextFormField(
                controller: _searchController,
                decoration: InputDecoration(
                  labelText: a_store_name_s,
                  suffixIcon: Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.grey[200],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(32)),
                    borderSide: BorderSide(color: Colors.grey, width: 2),
                  ),
                ),
              ),
              SizedBox(height: 16),

              // العنوان
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text('$my_store_l', style: style_text_titel),
                ),
              ),
              SizedBox(height: 16),

              // عرض البيانات
              Expanded(
                child:
                    stores.isLoading
                        ? Center(child: CircularProgressIndicator())
                        : error != null
                        ? Center(child: Text(error))
                        : filteredStores.isEmpty
                        ? Center(child: Text(my_stores_not_found))
                        : GridView.builder(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount:
                                    crossAxisCount, // استخدام القيمة الديناميكية
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                                childAspectRatio: 1.2,
                              ),
                          itemCount: filteredStores.length,
                          itemBuilder: (context, index) {
                            final store = filteredStores[index];
                            return GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder:
                                        (context) => ShowMyStoreData(
                                          store: store,
                                          user: widget.user,
                                          page_view: widget.page_view,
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
                                    // صورة المتجر
                                    Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        image: DecorationImage(
                                          image:
                                              store.store_photo.isNotEmpty
                                                  ? NetworkImage(
                                                    _getImageUrl(
                                                      store.store_photo,
                                                    ),
                                                  )
                                                  : AssetImage(
                                                        'assets/images/default_store.png',
                                                      )
                                                      as ImageProvider,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                    // التدرج
                                    Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.transparent,
                                            Colors.black.withOpacity(0.6),
                                          ],
                                        ),
                                      ),
                                    ),
                                    // معلومات المتجر
                                    Positioned(
                                      bottom: 12,
                                      left: 12,
                                      right: 12,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            store.store_name,
                                            style: style_text_normal_w.copyWith(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                            maxLines: 1,
                                          ),
                                          SizedBox(height: 4),
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.location_on,
                                                color: Colors.white,
                                                size: 14,
                                              ),
                                              SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                  store.store_place,
                                                  style: style_text_normal_w
                                                      .copyWith(fontSize: 12),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  maxLines: 1,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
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
      ),
    );
  }
}
