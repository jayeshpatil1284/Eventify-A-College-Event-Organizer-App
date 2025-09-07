import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async'; // Import for Timer
import '../../config/routes.dart'; // Import your AppRoutes

class SignupPage extends StatefulWidget {
  final String userType; // "students" or "faculties"

  const SignupPage({Key? key, required this.userType}) : super(key: key);

  @override
  _SignupPageState createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();

  final FocusNode usernameFocusNode = FocusNode();
  final FocusNode passwordFocusNode = FocusNode();
  final FocusNode confirmPasswordFocusNode = FocusNode();

  String errorMessage = '';
  String passwordErrorMessage = '';
  bool isLoading = false;
  bool isPasswordVisible = false;
  bool isConfirmPasswordVisible = false;
  bool isUsernameValid = false;
  bool isPasswordValid = false;
  bool isVerifyingUsername = false;
  bool isPasswordCreated = false;
  String successMessage = '';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;


  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      SystemChrome.setSystemUIOverlayStyle(
        const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          systemNavigationBarColor: Color(0xff78D1EF),
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
      );
    });
  }

  Future<void> verifyUsername() async {
    String username = usernameController.text.trim();
    if (username.length != 9) {
      setState(() {
        isUsernameValid = false;
        errorMessage = '';
      });
      return;
    }

    setState(() {
      isVerifyingUsername = true;
    });

    try {
      var userCollection = widget.userType;
      // If it's admin, we check the 'ID' field; otherwise, we check 'ZPRN'
      Query query;
      if (widget.userType == 'admins') {
        query = _firestore.collection(userCollection).where('ID', isEqualTo: username); // Admins use ID
      } else {
        query = _firestore.collection(userCollection).where('ZPRN', isEqualTo: username); // Students/Faculties use ZPRN
      }

      var userDoc = await query.get();


      setState(() {
        if (userDoc.docs.isNotEmpty) {
          isUsernameValid = true;
          errorMessage = '';

          // For students/faculties, check if the password is already created
          if (widget.userType != 'admins') {
            var password = userDoc.docs.first['Password'];
            isPasswordCreated = password != null && password.isNotEmpty;

            if (isPasswordCreated) {
              errorMessage = 'Password already created. Please login.';
            }
          } else {
            // Admin-specific logic: Check if Admin's password exists.
            if (userDoc.docs.first['Password'] != null &&
                userDoc.docs.first['Password'].isNotEmpty) {
              errorMessage = 'Admin account exists, please log in.';
            }
          }
        } else {
          isUsernameValid = false;
          errorMessage = 'Username does not exist. Please check again.';
        }
      });
    } catch (e) {
      setState(() {
        isUsernameValid = false;
        errorMessage = 'An error occurred. Please try again.';
      });
    } finally {
      setState(() {
        isVerifyingUsername = false;
      });
    }
  }

  Future<void> createPassword() async {
    String username = usernameController.text.trim();
    var userCollection = widget.userType;

    try {
      Query query;
      if (widget.userType == 'admins') {
        query = _firestore.collection(userCollection).where('ID', isEqualTo: username); // Admins use ID
      } else {
        query = _firestore.collection(userCollection).where('ZPRN', isEqualTo: username); // Students/Faculties use ZPRN
      }

      var userDoc = await query.limit(1).get().then((querySnapshot) => querySnapshot.docs.first);

      if (userDoc.exists) {
        String password = passwordController.text.trim();
        String confirmPassword = confirmPasswordController.text.trim();

        if (password != confirmPassword) {
          setState(() {
            passwordErrorMessage = 'Passwords do not match';
          });
          return;
        }

        setState(() {
          isLoading = true;
          passwordErrorMessage = '';
        });

        if (userDoc['Password'] == null || userDoc['Password'] == '') {
          await _firestore.collection(userCollection).doc(userDoc.id).update({
            'Password': password,
          });

          // Fetch email from Firestore
          String email = userDoc['Email'];

          // Now, create the user in Firebase Authentication
          try {
            UserCredential userCredential = await FirebaseAuth.instance
                .createUserWithEmailAndPassword(
              email: email,
              password: password,
            );

            setState(() {
              errorMessage = '';
              successMessage = 'Password saved successfully!';
            });

            Timer(Duration(seconds: 1), () {
              // After password is saved, redirect to the main login page
              Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.login, // Main login page route
                    (route) => false, // Remove all routes from the stack
              );
            });
          } catch (e) {
            setState(() {
              errorMessage =
              'Failed to create user in Firebase Auth: ${e.toString()}';
            });
          }
        } else {
          setState(() {
            errorMessage = 'Password already created. Please login.';
          });
        }
      } else {
        setState(() {
          errorMessage = 'No record found with this ZPRN.';
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = 'An error occurred: ${e.toString()}';
      });
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void validatePassword(String password) {
    final regex = RegExp(r'^(?=.*[A-Z])(?=.*[a-z])(?=.*[0-9])(?=.*[!@#$%^&*(),.?":{}|<>]).{8,}$');

    setState(() {
      isPasswordValid = regex.hasMatch(password);
    });
  }

  String capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("Sign Up - ${capitalize(widget.userType)}"),
        backgroundColor: Colors.white,
        titleSpacing: 2.0,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: size.width * 0.05,
          vertical: size.height * 0.02,
        ),
        child: Column(
          children: [
            Image.asset(
              'assets/images/signup.png',
              height: size.height * 0.35,
            ),
            SizedBox(height: size.height * 0.01),

            // 🔵 Glass Container Starts Here
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12.0, sigmaY: 12.0),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Color(0xff78D1EF).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Color(0xff78D1EF).withOpacity(0.3)),
                  ),
                  child: Column(
                    children: [
                      // Username Field
                      TextField(
                        controller: usernameController,
                        focusNode: usernameFocusNode,
                        maxLength: 9,
                        cursorColor:  Colors.black,
                        decoration: InputDecoration(
                          labelText: 'Username (ZPRN/ID)',
                          labelStyle: TextStyle(
                            color: usernameFocusNode.hasFocus || isUsernameValid
                                ? Colors.black
                                : Colors.black,
                          ),
                          border: const OutlineInputBorder(),
                          focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: Colors.black),
                          ),
                          errorText: errorMessage.isNotEmpty &&
                              errorMessage != 'Passwords do not match'
                              ? errorMessage
                              : null,
                          suffixIcon: isVerifyingUsername
                              ? const Padding(
                            padding: EdgeInsets.all(8.0),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.black),
                            ),
                          )
                              : isUsernameValid
                              ? const Icon(Icons.check_circle, color: Colors.green)
                              : (errorMessage.isNotEmpty
                              ? const Icon(Icons.error, color: Colors.red)
                              : null),
                        ),
                        onChanged: (value) {
                          if (value.length == 9) {
                            verifyUsername();
                          } else {
                            setState(() {
                              isUsernameValid = false;
                              errorMessage = '';
                            });
                          }
                        },
                      ),
                      SizedBox(height: size.height * 0.02),

                      if (isUsernameValid && !isPasswordCreated)
                        Column(
                          children: [
                            // Create Password
                            TextField(
                              controller: passwordController,
                              focusNode: passwordFocusNode,
                              cursorColor: const Color(0xff000000),
                              decoration: InputDecoration(
                                labelText: 'Create Password',
                                labelStyle: TextStyle(
                                  color: passwordFocusNode.hasFocus || isPasswordValid
                                      ? Colors.black
                                      : Colors.black,
                                ),
                                border: const OutlineInputBorder(),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.black),
                                ),
                                suffixIcon: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    isPasswordValid
                                        ? const Icon(Icons.check_circle, color: Colors.green)
                                        : const SizedBox.shrink(),
                                    IconButton(
                                      icon: Icon(
                                        isPasswordVisible
                                            ? Icons.visibility
                                            : Icons.visibility_off,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          isPasswordVisible = !isPasswordVisible;
                                        });
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              keyboardType: TextInputType.visiblePassword,
                              obscureText: !isPasswordVisible,
                              onChanged: (value) {
                                validatePassword(value);
                              },
                            ),
                            SizedBox(height: size.height * 0.015),

                            if (!isPasswordValid && passwordController.text.isNotEmpty)
                              const Text(
                                'Password must be at least 8 characters long, include a symbol, and contain at least one uppercase, lowercase letter, and a number.',
                                style: TextStyle(color: Colors.red),
                              ),

                            SizedBox(height: size.height * 0.02),

                            // Confirm Password
                            TextField(
                              controller: confirmPasswordController,
                              focusNode: confirmPasswordFocusNode,
                              cursorColor: const Color(0xff000000),
                              decoration: InputDecoration(
                                labelText: 'Confirm Password',
                                labelStyle: TextStyle(
                                  color: confirmPasswordFocusNode.hasFocus ||
                                      isPasswordValid
                                      ? Colors.black
                                      : Colors.black,
                                ),
                                border: const OutlineInputBorder(),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(color: Colors.black),
                                ),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    isConfirmPasswordVisible
                                        ? Icons.visibility
                                        : Icons.visibility_off,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      isConfirmPasswordVisible =
                                      !isConfirmPasswordVisible;
                                    });
                                  },
                                ),
                              ),
                              keyboardType: TextInputType.visiblePassword,
                              obscureText: !isConfirmPasswordVisible,
                            ),
                            SizedBox(height: size.height * 0.02),

                            if (passwordErrorMessage.isNotEmpty)
                              Text(passwordErrorMessage,
                                  style: const TextStyle(color: Colors.red)),
                          ],
                        ),

                      SizedBox(height: size.height * 0.02),

                      isLoading
                          ? const CircularProgressIndicator(
                        valueColor:
                        AlwaysStoppedAnimation<Color>(Colors.black),
                      )
                          : ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xff000000),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                          elevation: 5,
                        ),
                        onPressed: isUsernameValid &&
                            !isPasswordCreated &&
                            isPasswordValid
                            ? createPassword
                            : null,
                        child: Text(
                          'Save Password',
                          style: TextStyle(
                            color: isUsernameValid &&
                                !isPasswordCreated &&
                                isPasswordValid
                                ? Colors.white
                                : Colors.white38,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // 🔵 Glass Container Ends Here

            if (successMessage.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12.0),
                child: Text(
                  successMessage,
                  style: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
