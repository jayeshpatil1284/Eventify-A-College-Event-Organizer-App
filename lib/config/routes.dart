import 'package:flutter/material.dart';
import '../pages/shared/onboarding_screen.dart';
import '../pages/student/student_dashboard.dart'; // Student Dashboard
import '../pages/shared/signup_page.dart'; // Common Signup Page
import '../pages/shared/forgot_password.dart'; // Forgot Password Page
import '../pages/student/student_login.dart'; // Student Login Page
import '../pages/faculty/faculty_login.dart'; // Faculty Login Page
import '../pages/shared/login_page.dart'; // Main Login Page
import '../pages/admin/admin_dashboard.dart'; // Admin Dashboard Page
import '../pages/admin/admin_login.dart'; // Admin Login Page
import '../pages/faculty/explorePage.dart'; // Faculty Dashboard


class AppRoutes {
  static const String onboarding = '/onboarding';
  static const String login = '/';
  static const String facultyLogin = '/facultyLogin';
  static const String signup = '/signup';
  static const String studentDashboard = '/dashboard';
  static const String forgotPassword = '/forgotPassword';
  static const String studentLogin = '/studentLogin';
  static const String adminLogin = '/adminLogin'; // Admin login route
  static const String adminDashboard = '/adminDashboard'; // Admin dashboard route
  static const String facultyDashboard = '/facultyDashboard'; // New route for faculty dashboard

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case onboarding:
        return MaterialPageRoute(builder: (_) => const OnboardingScreen());
      case login:
        return MaterialPageRoute(builder: (_) => const LoginPage());

      case studentLogin:
        return MaterialPageRoute(builder: (_) => const StuLoginPage());

      case facultyLogin:
        return MaterialPageRoute(builder: (_) => const FacLoginPage());

      case adminLogin:
        return MaterialPageRoute(builder: (_) => const AdminLoginPage()); // Admin Login Page

      case signup:
        final userType = settings.arguments as String? ?? 'students';
        return MaterialPageRoute(
          builder: (_) => SignupPage(userType: userType),
        );

      case studentDashboard:
        return MaterialPageRoute(builder: (_) => const StudentDashboard());

      case adminDashboard:
        return MaterialPageRoute(builder: (_) => const AdminDashboard()); // Admin Dashboard Page

      case facultyDashboard: // Add route for Faculty Dashboard
        return MaterialPageRoute(builder: (_) => const ExplorePage());

      case forgotPassword:
        final userType = settings.arguments as String? ?? 'students'; // Get user type from arguments
        return MaterialPageRoute(
          builder: (_) => ForgotPasswordPage(userType: userType),
        );

      default:
        return MaterialPageRoute(builder: (_) => const LoginPage());
    }
  }
}
