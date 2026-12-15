import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:small_stores_test/views/editprofile.dart';

import '../services/api_service.dart';
import 'appbar.dart';
import 'drawer.dart';
import '../main.dart';
import '../models/usermodel.dart';
import '../providers/profile_provider.dart';
import '../core/theme/style.dart';import '../core/constants/variables.dart';

class Profile extends ConsumerStatefulWidget {
  final User user;

  const Profile({Key? key, required this.user}) : super(key: key);

  @override
  ConsumerState<Profile> createState() => _Profile();
}

class _Profile extends ConsumerState<Profile> {
  late final Object _instanceKey;

  final List<Color> colors = [
    Color(0xFFFFBC04), // برتقالي
    Color(0xFF073934),
    Colors.pink,
    Colors.grey,
    Colors.black,
    Color(0xFFC3FBBB),
    Color(0xFFFDA0E0),
    Color(0xFF9F5F8E),
    Color(0xFF088C91),
  ];
  @override
  void initState() {
    super.initState();
    _instanceKey = Object();
    // TODO: Move theme and locale to providers in Phase 3.
    loadColor().then((_) {
      setState(() {}); // لتحديث الواجهة بعد تحميل اللون
    });
    loadLanguage().then((_) {
      setState(() {}); // لتحديث الواجهة بعد تحميل اللغة
    });
  }

  void updateLanguage(String lang) {
    setState(() {
      language_app = lang;
    });
  }

  @override
  Widget build(BuildContext context) {
    final instance = (userId: widget.user.id, instanceKey: _instanceKey);
    final profile = ref.watch(profileProvider(instance));
    final user = profile.asData?.value.user;
    return Scaffold(
      appBar: CustomAppBar(), // اختياري
      drawer: CustomDrawer(user: widget.user), // اختياري
      body:
          profile.isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                child: Center(
                  child: Column(
                    children: [
                      ProfileBody(
                        user_id: widget.user.id,
                        profileInstance: instance,
                      ),
                      Text('$color_app', style: style_text_titel),
                      SizedBox(height: 16),
                      GridView.count(
                        crossAxisCount: 6,
                        shrinkWrap: true,
                        physics: NeverScrollableScrollPhysics(),
                        childAspectRatio: 1, // يخلي كل خانة مربعة
                        children:
                            colors.map((c) {
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    color_main = c;
                                    saveColor(c);
                                  });
                                  (context
                                          .findAncestorStateOfType<
                                            MyAppState
                                          >())
                                      ?.updateTheme();
                                },
                                child: Center(
                                  // يحافظ على الحجم
                                  child: Container(
                                    width: 60, // حجم ثابت
                                    height: 60,
                                    decoration: BoxDecoration(
                                      color: c,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color:
                                            color_main == c
                                                ? color_Secondary
                                                : Colors.transparent,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                      ),
                      SizedBox(height: 16),
                      Text(language_l, style: style_text_titel),

                      RadioListTile<String>(
                        title: Text("العربية"),
                        value: "ar",
                        groupValue: language_app,
                        onChanged: (val) async {
                          setState(() {
                            language_app = val!;
                          });
                          await saveLanguage(language_app); // حفظ اللغة
                          (context.findAncestorStateOfType<MyAppState>())
                              ?.updateLanguage(language_app);

                          // ✅ إعادة تحميل الصفحة تلقائياً
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => Profile(user: widget.user),
                            ),
                          );
                        },
                      ),

                      RadioListTile<String>(
                        title: Text("English"),
                        value: "en",
                        groupValue: language_app,
                        onChanged: (val) async {
                          setState(() {
                            language_app = val!;
                          });
                          await saveLanguage(language_app); // حفظ اللغة
                          (context.findAncestorStateOfType<MyAppState>())
                              ?.updateLanguage(language_app);

                          //  إعادة تحميل الصفحة تلقائياً
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => Profile(user: widget.user),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          if (user != null) {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => EditProfile(user: user), // ✅ مرر المستخدم
              ),
            );
            if (!mounted) return;
            ref.invalidate(profileProvider(instance));
          } else {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(a_loading_data)));
          }
        },
        child: Icon(Icons.edit, color: Colors.white),
        backgroundColor: color_main,
      ),
    );
  }
}

class ProfileBody extends ConsumerStatefulWidget {
  final int user_id;
  final ProfileInstance? profileInstance;

  const ProfileBody({super.key, required this.user_id, this.profileInstance});

  @override
  ConsumerState<ProfileBody> createState() => _ProfileBodyState();
}

class _ProfileBodyState extends ConsumerState<ProfileBody> {
  late final Object _instanceKey;

  @override
  void initState() {
    super.initState();
    _instanceKey = Object();
  }

  String _getUserTypeText(int type) {
    if (type < 1) {
      return a_user_type_admin;
    } else if (type == 1) {
      return a_user_type_store_owner;
    } else if (type == 2) {
      return a_user_type_regular;
    } else {
      return 'غير معروف';
    }
  }

  // دالة لتحويل رابط الصورة إذا كان نسبي
  String _getImageUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    if (!url.startsWith('http')) {
      // الرابط نسبي، نضيف الـ baseUrlImg
      return ApiService.baseUrlImg + url.split('/storage/').last;
    }
    return url;
  }

  @override
  Widget build(BuildContext context) {
    final instance =
        widget.profileInstance ??
        (userId: widget.user_id, instanceKey: _instanceKey);
    final profile = ref.watch(profileProvider(instance));
    if (profile.isLoading) return Center(child: CircularProgressIndicator());

    final user = profile.asData?.value.user;
    if (user == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // معلومات المستخدم كما عندك
          SizedBox(height: 32),
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 70,
                  backgroundImage:
                      (user.profile_photo != null &&
                              user.profile_photo!.isNotEmpty)
                          ? NetworkImage(user.profile_photo!)
                          : AssetImage('assets/images/img_3.png')
                              as ImageProvider,
                  backgroundColor: Colors.grey[200],
                ),
                SizedBox(height: 32),
                Text(
                  '$a_user_name_s: ${user.name}',
                  style: style_text_normal,
                  textAlign: TextAlign.right,
                ),
                SizedBox(height: 16),
                Text(
                  '$a_user_email_s: ${user.email}',
                  style: style_text_normal,
                  textAlign: TextAlign.right,
                ),
                SizedBox(height: 16),
                Text(
                  '$a_user_phone_s: ${user.phone}',
                  style: style_text_normal,
                  textAlign: TextAlign.right,
                ),
                SizedBox(height: 16),
                Text(
                  '$type_user: ${_getUserTypeText(user.type)}',
                  style: style_text_normal,
                  textAlign: TextAlign.right,
                ),
              ],
            ),
          ),

          // هنا نضيف اختيار اللون
        ],
      ),
    );
  }
}
