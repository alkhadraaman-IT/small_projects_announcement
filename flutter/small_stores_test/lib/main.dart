import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:small_stores_test/views/addannouncement.dart';
import 'package:small_stores_test/views/addproduct.dart';
import 'package:small_stores_test/views/addstore.dart';
import 'package:small_stores_test/views/announcement.dart';
import 'package:small_stores_test/views/chekpasswordcode.dart';
import 'package:small_stores_test/views/createuser.dart';
import 'package:small_stores_test/views/editproduct.dart';
import 'package:small_stores_test/views/firstlaunch.dart';
import 'package:small_stores_test/views/forgotpassword.dart';
import 'package:small_stores_test/views/login.dart';
import 'package:small_stores_test/views/product.dart';
import 'package:small_stores_test/views/profile.dart';
import 'package:small_stores_test/views/restpassword.dart';
import 'package:small_stores_test/views/showmystoredata.dart';
import 'core/theme/style.dart';
import 'views/about.dart';
import 'views/editprofile.dart';
import 'views/home.dart';
import 'models/usermodel.dart';
import 'views/showproduct.dart';
import 'views/showstore.dart';
import 'views/showstoredata.dart';
import 'views/splashscreen.dart';
import 'views/store.dart';
import 'core/constants/variables.dart';

// TODO: remove appContainer in Phase 2 when screens become ConsumerWidget.
// The container is owned by the app process and lives for its entire lifetime.
late final ProviderContainer appContainer;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadColor(); // تحميل اللون من الذاكرة
  await loadLanguage(); // تحميل اللغة من الذاكرة
  appContainer = ProviderContainer();
  runApp(
    UncontrolledProviderScope(container: appContainer, child: const MyApp()),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => MyAppState();
}

class MyAppState extends State<MyApp> {
  void updateTheme() {
    setState(() {}); // يعيد بناء الـ MaterialApp باللون الجديد
  }

  void updateLanguage(String lang) async {
    await saveLanguage(lang);
    setState(() {
      language_app = lang;
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = User(
      name: "user6",
      email: "user6@test.com",
      phone: '0988311222',
      password: "123456",
      profile_photo: "profile1.jpg",
      type: 0,
      status: 1,
      id: 2,
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: Locale(language_app), // استخدام اللغة المحفوظة
      title: 'Dukkani',
      theme: ThemeData(
        scaffoldBackgroundColor: color_background,
        tabBarTheme: tabBarTheme(color_main),
        inputDecorationTheme: InputDecorationTheme(
          focusedBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: color_Secondary),
          ),
          enabledBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: Colors.grey),
          ),
          labelStyle: TextStyle(color: color_Secondary),
        ),
        progressIndicatorTheme: ProgressIndicatorThemeData(
          color: color_Secondary,
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: color_main,
        ),
      ),
      builder: (context, child) {
        return Directionality(
          textDirection:
              language_app == "ar" ? TextDirection.rtl : TextDirection.ltr,
          child: child!,
        );
      },
      home: Splashscreen(),
    );
  }
}
