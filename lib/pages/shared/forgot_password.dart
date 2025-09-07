import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../config/routes.dart'; // Import your AppRoutes

class ForgotPasswordPage extends StatefulWidget {
  final String userType; // 'students' or 'faculties'

  const ForgotPasswordPage({Key? key, required this.userType}) : super(key: key);

  @override
  _ForgotPasswordPageState createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final TextEditingController usernameController = TextEditingController();
  bool isUsernameVerified = false;
  bool isLoading = false;
  String errorMessage = '';
  String successMessage = '';
  bool isValidationStarted = false;
  bool isZPRNComplete = false;

  @override
  void initState() {
    super.initState();
    // Set transparent status bar and themed nav bar
    WidgetsBinding.instance.addPostFrameCallback((_) {
      SystemChrome.setSystemUIOverlayStyle(
        const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent, // Transparent status bar
          statusBarIconBrightness: Brightness.dark, // Icons for light bg
          systemNavigationBarColor: Color(0xfffeacb2), // Match your Scaffold bg
          systemNavigationBarIconBrightness: Brightness.dark, // Icons for light bg
        ),
      );
    });
  }


  Future<void> verifyUsername(String username) async {
    if (username.isEmpty || username.length != 9) {
      setState(() {
        isUsernameVerified = false;
      });
      return;
    }

    try {
      setState(() {
        isLoading = true;
        isValidationStarted = true;
      });

      String collectionName = widget.userType;
      var snapshot;

      if (widget.userType == 'admins') {
        snapshot = await FirebaseFirestore.instance
            .collection('admins')
            .where('ID', isEqualTo: username)
            .limit(1)
            .get();
      } else {
        snapshot = await FirebaseFirestore.instance
            .collection(collectionName)
            .where('ZPRN', isEqualTo: username)
            .limit(1)
            .get();
      }

      if (snapshot.docs.isNotEmpty) {
        var userDoc = snapshot.docs.first;
        var password = userDoc.data()['Password'];

        if (password == null || password.toString().trim().isEmpty) {
          setState(() {
            isUsernameVerified = false;
            errorMessage = 'Please Sign Up first';
          });
        } else {
          setState(() {
            isUsernameVerified = true;
            errorMessage = '';
          });
        }
      } else {
        setState(() {
          isUsernameVerified = false;
          errorMessage = widget.userType == 'admins'
              ? 'ID not found in Admin records'
              : 'ZPRN not found in ${widget.userType} records';
        });
      }
    } catch (e) {
      setState(() {
        isUsernameVerified = false;
        errorMessage = 'Error verifying username: ${e.toString()}';
      });
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void resetLink() async {
    if (usernameController.text.length != 9) {
      setState(() {
        errorMessage = 'Please enter a 9-character ZPRN or ID first';
      });
      return;
    }

    await verifyUsername(usernameController.text.trim());

    if (!isUsernameVerified) {
      setState(() {
        errorMessage = 'Please enter a valid ZPRN or ID first';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      String emailFromFirestore = await getEmailByUsername(usernameController.text.trim());

      final HttpsCallable callable = FirebaseFunctions.instanceFor(region: 'asia-south1')
          .httpsCallable('getAllAuthUsers');

      final HttpsCallableResult result = await callable();

      if (result.data == null || result.data['users'] == null) {
        throw Exception("Failed to fetch authentication users.");
      }

      List<dynamic> firebaseUsers = result.data['users'];

      bool emailMatchFound = firebaseUsers.any((user) =>
      user['email']?.toLowerCase() == emailFromFirestore.toLowerCase());

      if (emailMatchFound) {
        await FirebaseAuth.instance.sendPasswordResetEmail(email: emailFromFirestore);

        setState(() {
          successMessage = 'Password reset link sent to $emailFromFirestore';
        });

        Future.delayed(const Duration(seconds: 3), () {
          Navigator.pushReplacementNamed(context, AppRoutes.login);
        });
      } else {
        setState(() {
          errorMessage = 'Email mismatch with the authenticated user.';
        });
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        errorMessage = e.message ?? 'An error occurred while sending Reset Link';
      });
    } catch (e) {
      setState(() {
        errorMessage = 'Error: ${e.toString()}';
      });
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<String> getEmailByUsername(String username) async {
    String collectionName = widget.userType;
    var snapshot;

    if (widget.userType == 'admins') {
      snapshot = await FirebaseFirestore.instance
          .collection('admins')
          .where('ID', isEqualTo: username)
          .limit(1)
          .get();
    } else {
      snapshot = await FirebaseFirestore.instance
          .collection(collectionName)
          .where('ZPRN', isEqualTo: username)
          .limit(1)
          .get();
    }

    if (snapshot.docs.isNotEmpty) {
      return snapshot.docs.first['Email'];
    }
    throw Exception('Email not found');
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
        title: Text("Forgot Password - ${capitalize(widget.userType)}"),
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        titleSpacing: 2.0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Image.asset(
              'assets/images/forgotpassword.png',
              height: size.height * 0.35,
            ),
            SizedBox(height: size.height * 0.02),
            if (errorMessage.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10.0),
                child: Text(
                  errorMessage,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            if (successMessage.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10.0),
                child: Text(
                  successMessage,
                  style: const TextStyle(color: Colors.black),
                ),
              ),

            /// ✨ Glass Container with TextField and Button
            ClipRRect(
              borderRadius: BorderRadius.circular(20.0),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20.0),
                  decoration: BoxDecoration(
                    color: Color(0xffe2545b).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20.0),
                    border: Border.all(color: Color(0xffe2545b).withOpacity(0.3)),
                  ),
                  child: Column(
                    children: [
                      TextField(
                        controller: usernameController,
                        maxLength: 9,
                        cursorColor: Colors.black,
                        decoration: InputDecoration(
                          labelText: 'Username(ZPRN/ID)',
                          border: const OutlineInputBorder(),
                          suffixIcon: isZPRNComplete
                              ? isLoading
                              ? const Padding(
                            padding: EdgeInsets.all(8.0),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                            ),
                          )
                              : (isUsernameVerified
                              ? const Icon(Icons.check_circle, color: Colors.green)
                              : const Icon(Icons.error, color: Colors.red))
                              : null,
                          focusedBorder: const OutlineInputBorder(
                            borderSide: BorderSide(color: Colors.black),
                          ),
                          labelStyle: const TextStyle(color: Colors.black),
                          floatingLabelStyle: const TextStyle(color: Colors.black),
                        ),
                        onChanged: (value) {
                          setState(() {
                            errorMessage = '';
                          });
                          if (value.length == 9) {
                            setState(() {
                              isZPRNComplete = true;
                            });
                            verifyUsername(value);
                          } else {
                            setState(() {
                              isZPRNComplete = false;
                              isValidationStarted = false;
                              isUsernameVerified = false;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xff000000),
                          fixedSize: const Size(double.infinity, 45),
                          elevation: 5,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        onPressed: isUsernameVerified ? resetLink : null,
                        child: const Text(
                          'Send Reset Link',
                          style: TextStyle(fontSize: 18, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            SizedBox(height: size.height * 0.02),
          ],
        ),
      ),
    );
  }
}
