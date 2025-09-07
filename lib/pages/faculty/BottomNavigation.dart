import 'package:flutter/material.dart';

// --- Theme Colors Definition ---
// It's highly recommended to define these in a separate theme file
// and access them via Theme.of(context) for better maintainability.
// For this example, I'm defining them directly here for clarity.
const Color primaryBlue = Color(0xff5a7ccf);       // A shade of blue, leaning towards purple-blue.
const Color lighterBlue = Color(0xff8a9eef);     // A lighter, slightly more desaturated blue, also with a hint of purple.
const Color darkerBlue = Color(0xff4663b8);      // A darker, more saturated blue.
const Color vibrantPurple = Color(0xff7a68d9);   // A shade of purple, quite vibrant.
const Color pastelBlue = Color(0xffa1b8ff);      // A very light, somewhat pastel blue.
const Color veryLightBlue = Color(0xffdbe4ff);   // An extremely light, almost white, blue.
const Color desaturatedBlue = Color(0xffb1c8f2); // A light, desaturated blue.
// --- End Theme Colors Definition ---

class CustomBottomNavigationBar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;
  final String? username;

  const CustomBottomNavigationBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.username,
  });

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home),
          label: 'Home',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.center_focus_strong),
          label: 'QR Scanner',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.add_circle),
          label: 'Add',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.library_books),
          label: 'Past Events',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
      currentIndex: currentIndex,
      selectedItemColor: darkerBlue,
      unselectedItemColor: desaturatedBlue,
      backgroundColor: Colors.white,
      onTap: (index) => onTap(index),
      type: BottomNavigationBarType.fixed,
      // --- Material 3 and Smaller Icons ---
      // Material 3 styling is often driven by the overall ThemeData.
      // To explicitly make icons smaller within BottomNavigationBar:
      iconSize: 20.0, // Smaller icon size (default is usually 24.0 or 28.0)
      // For Material 3, you might prefer NavigationBar over BottomNavigationBar
      // for more built-in M3 aesthetics like indicators.
      // However, if sticking with BottomNavigationBar, theme properties
      // are key for M3 look.
      selectedFontSize: 12.0, // Adjust selected label font size
      unselectedFontSize: 10.0, // Adjust unselected label font size
      selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold), // M3 often implies stronger selected states
      unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal),
    );
  }
}