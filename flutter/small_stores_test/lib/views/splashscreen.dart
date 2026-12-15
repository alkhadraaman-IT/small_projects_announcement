import 'package:flutter/material.dart';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';

import 'firstlaunch.dart';
import 'login.dart';
import '../main.dart' show appContainer;
import 'mainpage.dart';
import '../models/usermodel.dart';
import '../providers/auth_provider.dart';
import '../core/theme/style.dart';import '../core/constants/variables.dart';

class Splashscreen extends StatefulWidget {
  @override
  _Splashscreen createState() => _Splashscreen();
}

class _Splashscreen extends State<Splashscreen> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final prefs = await SharedPreferences.getInstance();

    bool isFirstLaunch = prefs.getBool('isFirstLaunch') ?? true;
    final token = (await appContainer.read(authProvider.future)).token;
    int? userType = prefs.getInt('userType');

    await Future.delayed(const Duration(seconds: 3)); // وقت السبلاتش

    if (isFirstLaunch) {
      await prefs.setBool('isFirstLaunch', false);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => FirstLaunch()),
      );
    } else if (token != null && token.isNotEmpty && userType != null) {
      // فيه مستخدم محفوظ
      User user = User(
        id: prefs.getInt('userId') ?? 0,
        name: prefs.getString('userName') ?? '',
        phone: prefs.getString('userPhone') ?? '',
        email: prefs.getString('userEmail') ?? '',
        password: '',
        profile_photo: prefs.getString('userPhoto') ?? image_user_path,
        type: prefs.getInt('userType') ?? 1,
        status: prefs.getInt('userStatus') ?? 1,
      );
      if (user.type == 0) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => MainPage(user: user)),
        );
      } else if (user.type == 1 || user.type == 2) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => MainPage(user: user)),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => Login()),
        );
      }
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => Login()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: color_main,
      body: Center(child: Text(app_name, style: style_name_app_w)),
    );
  }
}
