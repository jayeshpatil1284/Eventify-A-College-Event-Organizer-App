import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Add shared_preferences import
import '../config/firebase_options.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../config/routes.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/notification_service.dart'; // Import the new NotificationService file
import '../pages/shared/onboarding_screen.dart'; // 👈 Import the onboarding screen

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  // ✅ Set global status bar and nav bar style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent, // Transparent status bar
      statusBarIconBrightness: Brightness.dark, // Dark icons for light background
      systemNavigationBarColor: Colors.white, // Your app background
      systemNavigationBarIconBrightness: Brightness.dark, // Dark icons
    ),
  );

  // Initialize Firebase Messaging (notifications)
  await NotificationService.initialize();  // Initialize notifications globally

  SharedPreferences prefs = await SharedPreferences.getInstance();

  // 🔹 Check if onboarding has been completed
  bool hasCompletedOnboarding = prefs.getBool('hasCompletedOnboarding') ?? false;
  // Check for login status in SharedPreferences
  bool isStudentLoggedIn = await _checkLoginStatus('isStudentLoggedIn');
  bool isFacultyLoggedIn = await _checkLoginStatus('isFacultyLoggedIn');
  bool isAdminLoggedIn = await _checkLoginStatus('isAdminLoggedIn');

  // 🔹 Determine initial route
  String initialRoute = hasCompletedOnboarding
      ? await _getInitialRoute(isStudentLoggedIn, isFacultyLoggedIn, isAdminLoggedIn)
      : AppRoutes.onboarding; // 👈 Route to onboarding if not completed

  runApp(MyApp(initialRoute: initialRoute));
}

// Function to check login status for different users
Future<bool> _checkLoginStatus(String key) async {
  SharedPreferences prefs = await SharedPreferences.getInstance();
  return prefs.getBool(key) ?? false; // Return false by default if no value exists
}

// Function to determine the initial route based on login status
Future<String> _getInitialRoute(bool isStudentLoggedIn, bool isFacultyLoggedIn, bool isAdminLoggedIn) async {
  User? currentUser = FirebaseAuth.instance.currentUser;

  // If no user is logged in or there's an issue with login status, navigate to login screen
  if (currentUser == null) {
    return AppRoutes.login;
  }

  // Use SharedPreferences login state if available, or check the Firebase user
  String initialRoute = (isStudentLoggedIn)
      ? AppRoutes.studentDashboard
      : (isFacultyLoggedIn)
      ? AppRoutes.facultyDashboard
      : (isAdminLoggedIn)
      ? AppRoutes.adminDashboard
      : AppRoutes.login;

  return initialRoute;
}

class MyApp extends StatelessWidget {
  final String initialRoute;
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  MyApp({required this.initialRoute});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      initialRoute: initialRoute, // Use dynamic initialRoute
      onGenerateRoute: AppRoutes.generateRoute,
      theme: ThemeData(
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff3482ff)),
        useMaterial3: true,
      ),
      themeMode: ThemeMode.system,
      navigatorKey: navigatorKey, // <-- Passed navigatorKey here
     ),
    );
  }
}
