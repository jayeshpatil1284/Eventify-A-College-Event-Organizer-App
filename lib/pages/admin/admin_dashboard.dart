import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:eventify/config/routes.dart';
import 'package:eventify/pages/admin/list.dart';
import 'package:eventify/pages/admin/profile.dart';
import 'package:eventify/pages/shared/login_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:shared_preferences/shared_preferences.dart'; // Add shared_preferences import

class AdminDashboard extends StatefulWidget {
  // final String? username;

  const AdminDashboard({super.key});

  @override
  _AdminDashboardState createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  String? _profilePicUrl; // Variable to hold the profile picture URL
  String? name;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Define the theme gradients here
  final List<Gradient> cardGradients = [
    // Gradient from your theme color to a lighter blue
    LinearGradient(
      colors: [
        Color(0xff5a7ccf), // base color
        Color(0xff8a9eef), // lighter, more pastel blue
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),

    // Slightly deeper shade to base color for elegant depth
    LinearGradient(
      colors: [
        Color(0xff4663b8), // darker blue variant
        Color(0xff5a7ccf), // base color
      ],
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
    ),

    // Blue to soft purple tint gradient (matching the purple hint)
    LinearGradient(
      colors: [
        Color(0xff5a7ccf), // base color
        Color(0xff7a68d9), // soft purple
      ],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ),

    // Soft gradient from pastel blue to near white (for a clean, fresh feel)
    LinearGradient(
      colors: [
        Color(0xffa1b8ff), // pastel light blue
        Color(0xffdbe4ff), // very light blue (almost white)
      ],
      begin: Alignment.bottomLeft,
      end: Alignment.topRight,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _fetchProfilePic(); // Call the method to fetch the profile picture URL
  }

  @override
  void dispose() {
    super.dispose();
  }

  // Method to fetch the profile picture URL from Firestore and check if profile exists
  Future<void> _fetchProfilePic() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        print('User is not logged in');
        return;
      }

      String userEmail = user.email ?? "";
      print("Fetching data for user with email: $userEmail");

      // Query the 'facultys' collection to find the document with matching Email
      QuerySnapshot facultyQuery = await FirebaseFirestore.instance
          .collection('faculties')
          .where('Email', isEqualTo: userEmail)
          .limit(1)
          .get();

      if (facultyQuery.docs.isEmpty) {
        print("No Faculty document found for email: $userEmail");
        return;
      }

      DocumentSnapshot facultySnapshot = facultyQuery.docs.first;
      String facultyDocId = facultySnapshot.id; // Get the faculty document ID
      print("Faculty document found with ID: $facultyDocId");

      // Now, check if the Profile sub-collection exists dynamically using the facultyDocId
      QuerySnapshot profileQuery = await FirebaseFirestore.instance
          .collection('faculties')
          .doc(facultyDocId)
          .collection('Profile')
          .limit(1)
          .get();

      if (profileQuery.docs.isEmpty) {
        // Show a dialog if the profile does not exist
        return;
      }

      DocumentSnapshot profileDoc = profileQuery.docs.first;
      var profileData = profileDoc.data() as Map<String, dynamic>;

      setState(() {
        // Now set the profile picture URL
        _profilePicUrl =
            profileData['ProfilePicURL']; // Fetch the profile picture URL
        String fullName = profileData['Name'];

        // Extract the first name (the first part of the full name)
        name = fullName.split(' ')[0];
      });

      print("Profile picture URL fetched successfully!");
    } catch (e) {
      print("Error fetching profile picture: $e");
    }
  }

  Future<void> _logout(BuildContext context) async {
    try {
      // Remove the login state from SharedPreferences and set it to false
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', false); // Explicitly set it to false

      // Sign out from Firebase Authentication
      await FirebaseAuth.instance.signOut();

      // After logging out, navigate back to the login page
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const LoginPage(),
        ),
        ModalRoute.withName(
            AppRoutes.login), // Keeps the route with name 'login'
      ); // Navigate to login page
    } catch (e) {
      // Handle error if sign-out fails
      print("Sign-out error: $e");
    }
  }

  // Function to get greeting based on time
  String getGreeting() {
    DateTime now =
        DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
    int hour = now.hour;

    if (hour >= 5 && hour < 12) {
      return 'Good Morning!';
    } else if (hour >= 12 && hour < 17) {
      return 'Good Afternoon!';
    } else {
      return 'Good Evening!';
    }
  }

  // Custom isSameDay method to compare two DateTime objects
  bool isSameDay(DateTime? day1, DateTime day2) {
    if (day1 == null) return false;
    return day1.year == day2.year &&
        day1.month == day2.month &&
        day1.day == day2.day;
  }

  // Function to show profile options
  void _showProfileOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true, // Material 3 feature
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext context) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.person_outline, size: 28, color: Color(0xff5a7ccf)), // Theme color
                title: const Text(
                  'View Profile',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => ProfilePage()),
                  );
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout, size: 28, color: Colors.red),
                title: const Text(
                  'Logout',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.red,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _logout(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final user = FirebaseAuth.instance.currentUser;

    return WillPopScope(
      onWillPop: () async {
        // Close the app when the back button is pressed
        SystemNavigator.pop();
        return false; // Prevent the default back button action
      },
      child: Scaffold(
        backgroundColor: Colors.white, // Ensure a white background for consistency
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: size.height * 0.05),

              // Greeting and Profile Picture Row
             Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left section: Avatar, Name, and Greeting
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          GestureDetector(
                            onTap: () {
                              _showProfileOptions(context);
                            },
                            child: Material(
                              elevation: 4.0,
                              shape: const CircleBorder(),
                              shadowColor: Colors.black38,
                              child: CircleAvatar(
                                radius: size.width * 0.055,
                                backgroundImage: _profilePicUrl != null && _profilePicUrl!.isNotEmpty
                                    ? NetworkImage(_profilePicUrl!)
                                    : const AssetImage('assets/images/placeholder.png') as ImageProvider,
                              ),
                            ),
                          ),
                          SizedBox(width: 12), // spacing between avatar and name
                          Text(
                            'Hi, Admin 👋',
                            style: TextStyle(
                              fontSize: size.width * 0.05,
                              fontWeight: FontWeight.w500,
                              color: Colors.black,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      Text(
                        getGreeting(),
                        style: TextStyle(
                          fontSize: size.width * 0.06,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),

                  // Right: Circular Notification Icon
                  // GestureDetector(
                  //   onTap: () {
                  //     Navigator.push(
                  //       context,
                  //       PageRouteBuilder(
                  //         pageBuilder: (context, animation, secondaryAnimation) =>
                  //             Live(),
                  //         transitionsBuilder: (context, animation, secondaryAnimation, child) {
                  //           final offsetAnimation = Tween<Offset>(
                  //             begin: const Offset(0.0, -1.0), // Top-right corner
                  //             end: Offset.zero,
                  //           ).animate(CurvedAnimation(
                  //             parent: animation,
                  //             curve: Curves.easeOut,
                  //           ));

                  //           return SlideTransition(
                  //             position: offsetAnimation,
                  //             child: child,
                  //           );
                  //         },
                  //         transitionDuration: const Duration(milliseconds: 300),
                  //       ),
                  //     );
                  //   },
                  //   child: Material(
                  //     elevation: 4.0, // adjust the shadow strength
                  //     shape: const CircleBorder(), // make it circular
                  //     shadowColor: Colors.black38, // optional: controls shadow color
                  //     child: CircleAvatar(
                  //       radius: size.width * 0.055,
                  //       backgroundColor: Colors.grey[300],
                  //       child: Icon(
                  //         Icons.qr_code_scanner,
                  //         color: Colors.black,
                  //         size: size.width * 0.06,
                  //       ),
                  //     ),
                  //   ),
                  // ),
                ],
              ),

              SizedBox(height: size.height * 0.05),

              // Add two vertical cards with colors and styles
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    // Faculty Card with a colorful gradient background
                    Card(
                      elevation: 4, // Increased elevation for a floating effect
                      margin: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 8), // Adjusted horizontal margin
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                            16), // Softer, Material 3 corner
                      ),
                      clipBehavior: Clip.antiAlias, // Ensures ripple effect respects shape
                      child: InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ListPage("faculty"),
                            ),
                          );
                          print("Faculty card tapped");
                        },
                        child: Ink(
                          height: size.height * 0.15,
                          decoration: BoxDecoration(
                            gradient: cardGradients[0], // Using the first gradient from the theme
                          ),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(
                                  Icons.person_outline,
                                  size: 48,
                                  color: Colors.white,
                                ),
                                SizedBox(height: 10),
                                Text(
                                  "Faculty",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Student Card with a different gradient color
                    Card(
                      elevation: 4, // Increased elevation for a floating effect
                      margin: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 8), // Adjusted horizontal margin
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ListPage("student"),
                            ),
                          );
                          print("Student card tapped");
                        },
                        child: Ink(
                          height: size.height * 0.15,
                          decoration: BoxDecoration(
                            gradient: cardGradients[2], // Using a different gradient from the theme
                          ),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(
                                  Icons.school_outlined,
                                  size: 48,
                                  color: Colors.white,
                                ),
                                SizedBox(height: 10),
                                Text(
                                  "Student",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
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
            ],
          ),
        ),
      ),
    );
  }
}