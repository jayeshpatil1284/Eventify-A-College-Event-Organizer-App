import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart'; // Firebase Authentication (Not needed now but can be used later for other features)
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'admin_dashboard.dart'; // Import the Admin Dashboard Page
import '../shared/forgot_password.dart'; // Import Forgot Password Page
import '../shared/signup_page.dart'; // Import Sign Up Page
import 'package:cloud_firestore/cloud_firestore.dart'; // Add Firestore package for querying
import 'package:flutter/services.dart'; // Import for TextInputFormatter

class AdminLoginPage extends StatefulWidget {
  const AdminLoginPage({super.key});

  @override
  _AdminLoginPageState createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  String errorMessage = '';
  bool isLoading = false;
  bool obscurePassword = true; // To toggle password visibility

  // Function to update login status and store user type
  Future<void> _setLoginStatus(bool isLoggedIn) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(
        'isAdminLoggedIn', isLoggedIn); // Store student login state
    await prefs.setString('userType', 'admins'); // Save user type as 'student'
  }

  // Firestore-based login method (AdminID and Password)
  void login() async {
    if (usernameController.text.isEmpty || passwordController.text.isEmpty) {
      setState(() {
        errorMessage = 'Please enter both Admin ID and Password';
      });
      return;
    }

    // AdminID validation - Check if it is exactly 9 characters long
    if (usernameController.text.trim().length != 9) {
      setState(() {
        errorMessage = 'Admin ID must be exactly 9 characters long';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = ''; // Reset error message
    });

    try {
      // Query Firestore to check if Admin ID exists
      QuerySnapshot adminSnapshot = await FirebaseFirestore.instance
          .collection('admins')
          .where('ID', isEqualTo: usernameController.text.trim()) // Searching for AdminID field
          .get();

      if (adminSnapshot.docs.isEmpty) {
        // Admin ID doesn't exist in the database
        setState(() {
          errorMessage = 'Admin ID doesn\'t exist';
        });
        return;
      } else {
        // Get the admin document
        DocumentSnapshot adminDoc = adminSnapshot.docs.first;
        String adminEmail = adminDoc['Email']; // Get the email associated with ZPRN
        String? adminPassword = adminDoc['Password']; // Get the password field (may be null)

        // Check if the Password field exists and is not empty
        if (adminPassword!.isEmpty) {
          setState(() {
            errorMessage = 'Please Sign Up First. Password is not set.';
          });
          return;
        }

        // Try to sign in with the email and entered password
        FirebaseAuth auth = FirebaseAuth.instance;
        try {
          // Attempt to sign in with email and password
          await auth.signInWithEmailAndPassword(
            email: adminEmail,
            password: passwordController.text.trim(),
          );

          // If sign-in is successful, check Firestore password
          if (adminDoc['Password'] != passwordController.text.trim()) {
            // Update Firestore password if it doesn't match
            await FirebaseFirestore.instance
                .collection('admins')
                .doc(adminDoc.id)
                .update({'Password': passwordController.text.trim()});
          }
          await _setLoginStatus(true);
          // Navigate to the Admin Dashboard
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const AdminDashboard(),
            ),
          );
        } on FirebaseAuthException {
          // If password mismatch or other Firebase Auth issues
          setState(() {
            errorMessage = 'Incorrect Password';
          });
        }
      }
    } catch (e) {
      // Handle Firestore errors
      print("Error during login: $e");
      setState(() {
        errorMessage = 'An error occurred. Please try again later.';
      });
    } finally {
      setState(() {
        isLoading = false; // Stop loading spinner
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor:  Color(0xffffffff),
      appBar: AppBar(
        title: const Text("Admin Login"),
        backgroundColor:  Color(0xffffffff),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context); // Navigate back to HomePage
          },
        ),
        titleSpacing: 0, // Reduce the space between the leading icon and title
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            // Image at the top
            Transform.translate(
              offset: const Offset(0, -10),
              child: Image.asset(
                'assets/images/loginpagestud.png',
                height: size.height * 0.35, // Use responsive height
              ),
            ),
            SizedBox(height: size.height * 0.02),
// Glass container starts here
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Color(0xff29b894).withOpacity(0.2), // translucent white
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Color(0xff29b894).withOpacity(0.3),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    children: [
                      if (errorMessage.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10.0),
                          child: Text(
                            errorMessage,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),

                      TextField(
                        controller: usernameController,
                        cursorColor: Colors.black,
                        decoration: InputDecoration(
                          labelText: 'Username(ZPRN)',
                          border: const OutlineInputBorder(),
                          focusedBorder: const OutlineInputBorder(
                            borderSide:
                            BorderSide(color: Colors.black, width: 2.0),
                          ),
                          labelStyle: const TextStyle(color: Colors.black),
                          floatingLabelStyle:
                          const TextStyle(color: Colors.black),
                          alignLabelWithHint: true,
                        ),
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(9),
                        ],
                        onChanged: (text) {
                          setState(() {});
                        },
                      ),

                      Align(
                        alignment: Alignment.bottomRight,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Text(
                            '${usernameController.text.trim().length}/9',
                            style: TextStyle(
                              fontSize: 12.0,
                              color: Colors.black54,
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: size.height * 0.02),

                      TextField(
                        controller: passwordController,
                        cursorColor:  Colors.black,
                        obscureText: obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          border: const OutlineInputBorder(),
                          focusedBorder: const OutlineInputBorder(
                            borderSide:
                            BorderSide(color: Colors.black, width: 2.0),
                          ),
                          labelStyle: const TextStyle(color: Colors.black),
                          floatingLabelStyle:
                          const TextStyle(color: Colors.black),
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscurePassword
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                              color: Colors.black54,
                            ),
                            onPressed: () {
                              setState(() {
                                obscurePassword = !obscurePassword;
                              });
                            },
                          ),
                        ),
                      ),

                      SizedBox(height: size.height * 0.02),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          OutlinedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const ForgotPasswordPage(userType: 'admins'),
                                ),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.black),
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                            ),
                            child: const Text(
                              'Forgot Password?',
                              style: TextStyle(color: Colors.black),
                            ),
                          ),
                          OutlinedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const SignupPage(userType: "admins"),
                                ),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.black),
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                            ),
                            child: const Text(
                              'Sign Up',
                              style: TextStyle(color: Colors.black),
                            ),
                          ),
                        ],
                      ),


                      SizedBox(height: size.height * 0.04),

                      isLoading
                          ? const CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.black87),
                      )
                          : ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xff000000),
                          fixedSize: Size(double.infinity, 50),
                          elevation: 5,
                        ),
                        onPressed: login,
                        child: const Text(
                          'Log In',
                          style: TextStyle(fontSize: 20, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
