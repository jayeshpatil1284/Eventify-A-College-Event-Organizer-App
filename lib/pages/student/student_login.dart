import 'dart:ui'; // For ImageFilter

import 'package:firebase_auth/firebase_auth.dart'; // Firebase Authentication (Not needed now but can be used later for other features)
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Import shared_preferences
import 'student_dashboard.dart'; // Import the Student Dashboard Page
import '../shared/forgot_password.dart'; // Import Forgot Password Page
import '../shared/signup_page.dart'; // Import Sign Up Page
import '../../config/routes.dart';
import 'package:firebase_messaging/firebase_messaging.dart'; // Import FCM package
import 'package:cloud_firestore/cloud_firestore.dart'; // Add Firestore package for querying
import 'package:flutter/services.dart'; // Import for TextInputFormatter and SystemChrome

class StuLoginPage extends StatefulWidget {
  const StuLoginPage({Key? key}) : super(key: key);

  @override
  _StuLoginPageState createState() => _StuLoginPageState();
}

class _StuLoginPageState extends State<StuLoginPage> {
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  String errorMessage = '';
  bool isLoading = false;
  bool obscurePassword = true; // To toggle password visibility


  // Function to update login status and store user type
  Future<void> _setLoginStatus(bool isLoggedIn) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isStudentLoggedIn', isLoggedIn); // Store student login state
    await prefs.setString('userType', 'student'); // Save user type as 'student'
  }

  Future<void> updateFCMToken(String zprn) async {
    try {
      String? newFcmToken = await FirebaseMessaging.instance.getToken();
      if (newFcmToken == null) return;

      // Find the student document using ZPRN
      QuerySnapshot studentSnapshot = await FirebaseFirestore.instance
          .collection("students")
          .where("ZPRN", isEqualTo: zprn)
          .get();

      if (studentSnapshot.docs.isNotEmpty) {
        // Get the correct document ID
        String docId = studentSnapshot.docs.first.id;
        DocumentReference studentRef =
        FirebaseFirestore.instance.collection("students").doc(docId);

        // Check if the document has an existing FCM token
        DocumentSnapshot studentDoc = await studentRef.get();

        if (studentDoc.exists) {
          Map<String, dynamic> studentData =
          studentDoc.data() as Map<String, dynamic>;

          if (studentData.containsKey("FCMToken")) {
            String? existingToken = studentData["FCMToken"];

            // Update only if token is different
            if (existingToken != newFcmToken) {
              await studentRef.update({"FCMToken": newFcmToken});
            }
          } else {
            // If "FCMToken" field does not exist, create it
            await studentRef.set({"FCMToken": newFcmToken}, SetOptions(merge: true));
          }
        }
      }
    } catch (e) {
      print("❌ Error updating FCM token: $e");
    }
  }

  void login() async {
    if (usernameController.text.isEmpty || passwordController.text.isEmpty) {
      setState(() {
        errorMessage = 'Please enter both ZPRN and Password';
      });
      return;
    }

    // ZPRN validation - Check if it is exactly 9 characters long
    if (usernameController.text.trim().length != 9) {
      setState(() {
        errorMessage = 'ZPRN must be exactly 9 characters long';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = ''; // Reset error message
    });

    try {
      // Query Firestore to check if ZPRN exists
      QuerySnapshot studentSnapshot = await FirebaseFirestore.instance
          .collection('students')
          .where('ZPRN', isEqualTo: usernameController.text.trim()) // Searching for ZPRN field
          .get();

      if (studentSnapshot.docs.isEmpty) {
        // ZPRN doesn't exist in the database
        setState(() {
          errorMessage = 'ZPRN doesn\'t exist';
        });
        return;
      } else {
        // Get the student document
        DocumentSnapshot studentDoc = studentSnapshot.docs.first;
        String studentEmail = studentDoc['Email']; // Get the email associated with ZPRN
        String? studentPassword = studentDoc['Password']; // Get the password field (may be null)

        if (studentPassword == null || studentPassword.isEmpty) {
          // If the password is null or empty, ask the user to sign up first
          setState(() {
            errorMessage = 'Please sign up first. Password is not set.';
          });
          return;
        }

        // Try to sign in with the email and entered password
        FirebaseAuth auth = FirebaseAuth.instance;
        try {
          // Attempt to sign in with email and password
          await auth.signInWithEmailAndPassword(
            email: studentEmail,
            password: passwordController.text.trim(),
          );

          // If sign-in is successful, check Firestore password
          if (studentDoc['Password'] != passwordController.text.trim()) {
            // Update Firestore password if it doesn't match
            await FirebaseFirestore.instance
                .collection('students')
                .doc(studentDoc.id)
                .update({'Password': passwordController.text.trim()});
          }

          // Mark the user as logged in
          await _setLoginStatus(true); // Store the login state as true
          // ✅ Call the updateFCMToken function after successful login
          await updateFCMToken(usernameController.text.trim());

          // Navigate to the Student Dashboard
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => StudentDashboard(),
            ),
          );
        } on FirebaseAuthException catch (e) {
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
      backgroundColor: const Color(0xFFFFFFFF), // Light peach color background
      appBar: AppBar(
        title: const Text("Student Login"),
        backgroundColor: const Color(0xFFFFFFFF),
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
                height: size.height * 0.32, // Use responsive height
              ),
            ),
            SizedBox(height: size.height * 0.01),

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
                                  builder: (context) => const ForgotPasswordPage(userType: 'students'),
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
                                  builder: (context) => const SignupPage(userType: "students"),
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
