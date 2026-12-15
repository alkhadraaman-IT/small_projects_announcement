import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:small_stores_test/views/showfilerequests.dart';
import 'package:small_stores_test/views/showproductdata.dart';

import '../services/api_service.dart';
import '../services/user_api.dart';
import '../models/usermodel.dart';
import '../core/theme/style.dart';import '../core/constants/variables.dart';

class RegistratiOnUser extends StatefulWidget {
  @override
  _RegistratiOnUser createState() => _RegistratiOnUser();
}

class _RegistratiOnUser extends State<RegistratiOnUser> {
  final TextEditingController _searchController = TextEditingController();
  List<User> _allUsers = [];
  List<User> _filteredUsers = [];
  bool _isLoading = true;
  String _errorMessage = '';

  String getUserType(int type) {
    switch (type) {
      case 0:
        return a_user_type_admin;
      case 1:
        return a_user_type_store_owner;
      case 2:
        return a_user_type_regular;
      default:
        return 'Unknown';
    }
  }

  @override
  void initState() {
    super.initState();
    _loadUsers();
    _searchController.addListener(_filterUsers);
  }

  void _loadUsers() async {
    try {
      final users =
          await UserApi(
            apiService: ApiService(client: http.Client()),
          ).getno_deleteUser();
      setState(() {
        _allUsers = users;
        _filteredUsers = users;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = a_data_loading_error;
        _isLoading = false;
      });
    }
  }

  void _filterUsers() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredUsers =
          _allUsers.where((user) {
            final nameMatch = user.name.toLowerCase().contains(query);
            final emailMatch = user.email.toLowerCase().contains(query);
            return nameMatch || emailMatch;
          }).toList();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // دالة لتحويل رابط الصورة إذا كان نسبي أو كامل
  String getImageUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    if (!url.startsWith('http')) {
      // الرابط نسبي، نضيف baseUrlImg
      return ApiService.baseUrlImg + url.split('/storage/').last;
    }
    return url;
  }

  @override
  Widget build(BuildContext context) {
    // تحديد عدد الأعمدة بناءً على عرض الشاشة
    final screenWidth = MediaQuery.of(context).size.width;
    final crossAxisCount = screenWidth > 1200 ? 4 : (screenWidth > 800 ? 3 : 2);

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            // حقل البحث
            TextFormField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: a_search_users,
                suffixIcon: Icon(Icons.search),
                filled: true,
                fillColor: Colors.grey[200],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide(color: Colors.grey, width: 2),
                ),
              ),
            ),

            SizedBox(height: 16),

            // العنوان
            Align(
              alignment: Alignment.centerRight,
              child: Text(a_all_users, style: style_text_titel),
            ),

            SizedBox(height: 16),

            // الحالة
            if (_isLoading)
              Expanded(child: Center(child: CircularProgressIndicator()))
            else if (_errorMessage.isNotEmpty)
              Expanded(child: Center(child: Text(_errorMessage)))
            else if (_filteredUsers.isEmpty)
              Expanded(child: Center(child: Text(a_no_users_found)))
            else
              Expanded(
                child: GridView.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.2, // تحسين النسبة لتتناسب مع المحتوى
                  ),
                  itemCount: _filteredUsers.length,
                  itemBuilder: (context, index) {
                    final user = _filteredUsers[index];
                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ShowFilereQuests(user: user),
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
                            // صورة المستخدم
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                image: DecorationImage(
                                  image:
                                      (user.profile_photo != null &&
                                              user.profile_photo!.isNotEmpty)
                                          ? NetworkImage(user.profile_photo!)
                                          : AssetImage(
                                                'assets/images/img_3.png',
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

                            // الاسم والإيميل
                            Positioned(
                              bottom: 12,
                              right: 12,
                              left: 12,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      // الاسم على اليسار
                                      Flexible(
                                        child: Text(
                                          user.name,
                                          textAlign: TextAlign.left,
                                          style: style_text_normal_w.copyWith(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 1,
                                        ),
                                      ),
                                      // نوع المستخدم على اليمين
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.5),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        child: Text(
                                          getUserType(user.type),
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    user.email,
                                    style: style_text_normal_w.copyWith(
                                      fontSize: 14,
                                    ),
                                    textAlign: TextAlign.right,
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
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
    );
  }
}
