// lib/pages/shared/homepage.dart
import 'dart:ui';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../student/student_login.dart';
import '../faculty/faculty_login.dart';
import '../../widgets/typing_text.dart';
import '../admin/admin_login.dart';
import 'package:flutter/services.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({Key? key}) : super(key: key);

  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _buttonAnimation;

  @override
  void initState() {
    super.initState();
    _requestNotificationPermission();
    _requestStoragePermission();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _buttonAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );

    _animationController.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _requestNotificationPermission() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;
    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print("✅ Notifications Allowed");
    } else {
      print("❌ Notifications Denied");
    }
  }

  void _requestStoragePermission() async {
    if (await Permission.manageExternalStorage.isGranted ||
        await Permission.storage.isGranted) {
      print("✅ Storage permission granted");
    } else {
      PermissionStatus status;

      if (await Permission.manageExternalStorage.isDenied) {
        status = await Permission.manageExternalStorage.request();
      } else {
        status = await Permission.storage.request();
      }

      if (status.isGranted) {
        print("✅ Storage permission granted");
      } else {
        print("❌ Storage permission denied");
        openAppSettings();
      }
    }
  }

  Future<void> _navigateWithSlide(BuildContext context, Widget page) async {
    await Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (context, animation, secondaryAnimation) => page,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.ease;

          final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));

          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return WillPopScope(
        onWillPop: () async {
      // Exit the app completely
      SystemNavigator.pop();
      return false;
    },
    child: Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TypingText(
                text: 'Welcome to Eventify!',
                textStyle: TextStyle(
                  fontFamily: 'GoogleSans',
                  fontSize: size.width * 0.08,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              SizedBox(height: size.height * 0.06),

              Container(
                height: size.height * 0.35,
                width: size.width * 0.8,
                decoration: BoxDecoration(
                  image: const DecorationImage(
                    image: AssetImage('assets/images/homepage.png'),
                    fit: BoxFit.cover,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),

              SizedBox(height: size.height * 0.02),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Text(
                  "Join the fun and effortlessly dive into unforgettable events with Eventify!",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: size.width * 0.045,
                    color: Colors.black87,
                    fontFamily: 'GoogleSans',
                  ),
                ),
              ),

              SizedBox(height: size.height * 0.06),

              ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    width: size.width * 0.8,
                    decoration: BoxDecoration(
                      color: Color(0xff4c6497).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: Color(0xff4c6497).withOpacity(0.3),
                        width: 1.5,
                      ),
                    ),
                    child: FadeTransition(
                      opacity: _buttonAnimation,
                      child: Column(
                        children: [
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xff000000),
                              elevation: 4,
                              fixedSize: Size(size.width * 0.6, 50),
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () async {
                              await _navigateWithSlide(context, const StuLoginPage());
                            },
                            child: Text(
                              'Student Log in',
                              style: TextStyle(
                                fontFamily: 'GoogleSans',
                                color: Colors.white,
                                fontSize: size.width * 0.05,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xff000000),
                              elevation: 4,
                              fixedSize: Size(size.width * 0.6, 50),
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () async {
                              await _navigateWithSlide(context, const FacLoginPage());
                            },
                            child: Text(
                              'Faculty Log in',
                              style: TextStyle(
                                fontFamily: 'GoogleSans',
                                color: Colors.white,
                                fontSize: size.width * 0.05,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xff000000),
                              elevation: 4,
                              fixedSize: Size(size.width * 0.6, 50),
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () async {
                              await _navigateWithSlide(context, const AdminLoginPage());
                            },
                            child: Text(
                              'Admin Log in',
                              style: TextStyle(
                                fontFamily: 'GoogleSans',
                                color: Colors.white,
                                fontSize: size.width * 0.05,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}
