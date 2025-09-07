// profile Page

import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:eventify/config/routes.dart';
import 'package:eventify/pages/faculty/SkeletonLoader.dart';
import 'package:eventify/pages/shared/login_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Add shared_preferences import
import 'package:shimmer/shimmer.dart';

import 'BottomNavigation.dart';
import 'add.dart';
import 'completed_list.dart';
import 'explorePage.dart';
import 'qr_scanner.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  _ProfilePageState createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final int _selectedIndex = 3;
  final ImagePicker _picker = ImagePicker();
  File? _profileImage;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Faculty fields
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneNumberController = TextEditingController();
  // final TextEditingController departmentController = TextEditingController();
  final TextEditingController zprnController = TextEditingController();
  final TextEditingController addressController = TextEditingController();

  String? profilePicURL;
  String? _selectedBranch;

  bool _isEditing = false;
  bool _isLoading = true;

  final FocusNode _nameFocusNode = FocusNode();
  final FocusNode _zprnFocusNode = FocusNode();
  final FocusNode _rollNoFocusNode = FocusNode();
  final FocusNode _addressFocusNode = FocusNode();
  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _phoneNumberFocusNode = FocusNode();

  final List<String> departments = [
    'Computer',
    'IT',
    'Electrical',
    'Electronics',
    'Electronics & Computer',
    'R&A',
    'Mechanical',
    'Civil'
  ];

  @override
  void initState() {
    super.initState();
    _fetchFacultyData();
    if (profilePicURL != null && profilePicURL!.isNotEmpty) {
      precacheImage(NetworkImage(profilePicURL!), context);
    }
  }

  void _fetchFacultyData() async {
    User? user = _auth.currentUser;
    if (user == null) {
      print("User not logged in");
      return;
    }

    String userEmail = user.email ?? "";
    print("Fetching data for user with email: $userEmail");

    try {
      // Query the faculties collection to find the document with matching Email
      QuerySnapshot facultyQuery = await _firestore
          .collection('faculties')
          .where('Email', isEqualTo: userEmail)
          .limit(1)
          .get();

      if (facultyQuery.docs.isEmpty) {
        print("No faculty document found for email: $userEmail");
        setState(() => _isLoading = false);
        return;
      }

      DocumentSnapshot facultySnapshot = facultyQuery.docs.first;
      String facultyDocId = facultySnapshot.id; // Get the document ID
      print("Faculty document found with ID: $facultyDocId");

      // Now, fetch the Profile document dynamically
      QuerySnapshot profileQuery = await _firestore
          .collection('faculties')
          .doc(facultyDocId)
          .collection('Profile')
          .limit(1)
          .get();

      setState(() {
        emailController.text = facultySnapshot['Email'] ?? '';
        zprnController.text = facultySnapshot['ZPRN'] ?? '';
      });

      // print("Email Fetched Succesfully: ${facultyDocId.facultySnapshot['Email']}");

      if (profileQuery.docs.isEmpty) {
        print("Profile document not found for faculty ID: $facultyDocId");
        setState(() => _isLoading = false);
        return;
      }

      DocumentSnapshot profileDoc = profileQuery.docs.first;
      var profileData = profileDoc.data() as Map<String, dynamic>;

      setState(() {
        nameController.text = profileData['Name'] ?? '';
        phoneNumberController.text = profileData['Contact'] ?? '';
        _selectedBranch = profileData['Department'] ?? departments.first;
        addressController.text = profileData['Address'] ?? '';
        profilePicURL =
            profileData['ProfilePicURL']; // Store the profile image URL
        _isLoading = false;
      });

      print("Data successfully loaded!");
    } catch (e) {
      print("Error fetching faculty data: $e");
      setState(() => _isLoading = false);
    }
  }

  void _toggleEdit() {
    if (_isEditing) {
      // Validate form before saving
      if (_formKey.currentState!.validate()) {
        // Form is valid, proceed with saving
        setState(() {
          _isEditing = false;
        });
      }
    } else {
      // Enter edit mode
      setState(() {
        _isEditing = true;
      });
    }
  }

  void _saveProfile() async {
    if (_formKey.currentState!.validate()) {
      User? user = _auth.currentUser;
      if (user == null) return;

      try {
        String facultyDocId = user.uid; // Assuming user.uid is the facultyDocId

        // Fetch faculty document based on ZPRN
        QuerySnapshot facultyQuery = await _firestore
            .collection('faculties')
            .where('ZPRN', isEqualTo: zprnController.text)
            .limit(1)
            .get();

        if (facultyQuery.docs.isEmpty) {
          print("No faculty document found for ZPRN: ${zprnController.text}");
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('No faculty found for this ZPRN.')));
          return;
        }

        DocumentSnapshot facultySnapshot = facultyQuery.docs.first;
        String facultyDocQueryId = facultySnapshot.id;

        // Fetching email and ZPRN from the faculty document (these are non-editable)
        String email = facultySnapshot['Email'];
        String zprn = facultySnapshot['ZPRN'];

        // Fill in email and ZPRN fields, but don't allow editing them
        emailController.text = email;
        zprnController.text = zprn;

        // 🔹 Validate department before saving
        // String departmentValue = departmentController.text;
        // if (!departments.contains(departmentValue) || departmentValue.isEmpty) {
        //   departmentValue =
        //       departments.first; // Set a default department if invalid
        // }

        // Fetch profile document for the current faculty user
        QuerySnapshot profileQuery = await _firestore
            .collection('faculties')
            .doc(facultyDocQueryId)
            .collection('Profile')
            .limit(1)
            .get();

        if (profileQuery.docs.isEmpty) {
          // If no profile document exists, create a new one
          Map<String, dynamic> profileData = {
            'Name': nameController.text,
            'Contact': phoneNumberController.text,
            'Department': _selectedBranch ??
                departments.first, // 🔹 Use validated department
            'Address': addressController.text,
            'ProfilePicURL': profilePicURL ?? '',
            'Email': email,
            'ZPRN': zprn,
          };

          await _firestore
              .collection('faculties')
              .doc(facultyDocQueryId)
              .collection('Profile')
              .add(profileData);

          // If the profile image is selected, upload and store the URL
          if (_profileImage != null) {
            String? imageUrl = await _uploadProfileImage();
            if (imageUrl != null) {
              await _firestore
                  .collection('faculties')
                  .doc(facultyDocQueryId)
                  .collection('Profile')
                  .add({
                'ProfilePicURL': imageUrl,
              });
            }
          }
        } else {
          // Update existing profile
          DocumentSnapshot profileSnapshot = profileQuery.docs.first;
          String profileDocId = profileSnapshot.id;

          Map<String, dynamic> updatedData = {
            'Name': nameController.text,
            'Contact': phoneNumberController.text,
            'Department': _selectedBranch ??
                departments.first, // 🔹 Use validated department
            'Address': addressController.text,
            'ProfilePicURL': profilePicURL ?? '',
            'Email': email,
            'ZPRN': zprn,
          };

          await _firestore
              .collection('faculties')
              .doc(facultyDocQueryId)
              .collection('Profile')
              .doc(profileDocId)
              .update(updatedData);

          // If the profile image is selected, upload and update the profile image URL
          if (_profileImage != null) {
            String? imageUrl = await _uploadProfileImage();
            if (imageUrl != null) {
              await _firestore
                  .collection('faculties')
                  .doc(facultyDocQueryId)
                  .collection('Profile')
                  .doc(profileDocId)
                  .update({
                'ProfilePicURL': imageUrl,
              });
            }
          }
        }
      } catch (e) {
        print("Error updating profile: $e");
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error updating profile.')));
      }

      _toggleEdit(); // Finish editing
    }
  }

  Future<String?> _uploadProfileImage() async {
    try {
      // Upload image to Firebase Storage
      String fileName = DateTime.now().millisecondsSinceEpoch.toString();
      var storageRef =
          FirebaseStorage.instance.ref().child("profile_pics/$fileName");
      await storageRef.putFile(_profileImage!); // Upload the selected image

      // Get the download URL
      String downloadUrl = await storageRef.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      print("Error uploading profile image: $e");
      return null;
    }
  }

  Future<void> _logout(BuildContext context) async {
    try {
      // Remove the login state from SharedPreferences and set it to false
      SharedPreferences prefs = await SharedPreferences.getInstance();
      // await prefs.setBool('isLoggedIn', false); // Explicitly set it to false
      await prefs.remove('isFacultyLoggedIn');

      // Sign out from Firebase Authentication
      await FirebaseAuth.instance.signOut();

      // After logging out, navigate back to the login page
      Navigator.pushReplacementNamed(context, '/login'); // Adjust to your login route

    } catch (e) {
      // Handle error if sign-out fails
      print("Sign-out error: $e");
    }
  } /*void _logout() async {
    await _auth.signOut();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => LoginPage()),
    );
  }*/

  // Future<bool> _onWillPop() async {
  //   setState(() {
  //     _selectedIndex = 0;
  //   });
  //   Navigator.pushReplacement(
  //     context,
  //     MaterialPageRoute(
  //       builder: (context) => ExplorePage(),
  //     ),
  //   );
  //   return true;
  // }

  Future<void> _pickImage() async {
    if (!_isEditing) return; // Only allow picking image when editing

    final XFile? pickedFile =
        await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _profileImage = File(pickedFile.path);
      });
    }
  }

  /*Widget _buildEditableTextField(
      String label, TextEditingController controller) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: controller,
        enabled: _isEditing,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(),
        ),
      ),
    );
  }*/

  Widget _buildBranchDropdown(double fontSize) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.0),
      child: FormField<String>(
        validator: (value) {
          if (_selectedBranch == null || _selectedBranch!.trim().isEmpty) {
            return 'Please select a branch'; // Only show error if it's actually empty
          }
          return null;
        },
        builder: (FormFieldState<String> state) {
          return InputDecorator(
            decoration: InputDecoration(
              labelText: 'Branch',
              labelStyle: TextStyle(
                color:
                    _selectedBranch == null ? Colors.black : Color(0xff5a7ccf),
              ),
              border: OutlineInputBorder(),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Color(0xff5a7ccf), width: 2.0),
              ),
              errorText: state.errorText, // Display error message
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedBranch,
                hint: Text('Select your branch',
                    style: TextStyle(fontSize: fontSize)),
                isExpanded: true,
                items: departments.map((String branch) {
                  return DropdownMenuItem<String>(
                    value: branch,
                    child: Text(branch, style: TextStyle(fontSize: fontSize)),
                  );
                }).toList(),
                onChanged: _isEditing
                    ? (String? newValue) {
                        setState(() {
                          _selectedBranch = newValue;
                          state.didChange(
                              newValue); // 🔹 Update validation state
                        });
                      }
                    : null,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEditableTextField(String label, TextEditingController controller,
      {required double fontSize,
      bool isEmail = false,
      required FocusNode focusNode,
      bool isPhone = false,
      bool isName = false,
      bool isEditable = true}) {
    bool isEmpty = controller.text.isEmpty;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        enabled: _isEditing && isEditable,
        style: TextStyle(fontSize: fontSize),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
              color: (focusNode.hasFocus || !isEmpty)
                  ?  Color(0xff5a7ccf)
                  : Colors.black),
          border: OutlineInputBorder(),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Color(0xff3482ff), width: 2.0),
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Colors.grey),
          ),
        ),
        cursorColor: Color(0xff5a7ccf),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Please enter a value';
          }

          if (isPhone) {
            // Validate phone number (10 digits)
            if (!RegExp(r'^\d{10}$').hasMatch(value)) {
              return 'Please enter a valid 10-digit phone number';
            }
          }

          if (isName) {
            // Validate name format: First Middle Last
            if (!RegExp(r'^[A-Za-z]+(?: [A-Za-z]+){1,2}$').hasMatch(value)) {
              return 'Please enter a valid name (First Name / Middle Name / Surname)';
            }
          }

          if (isEmail) {
            // Validate email format
            if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value)) {
              return 'Please enter a valid email';
            }
          }
          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double screenHeight = MediaQuery.of(context).size.height;
    double avatarRadius = screenWidth * 0.15;
    double fieldFontSize = screenWidth * 0.04;

    int _selectedIndex = 3; // 🔧 Added index for bottom navigation
    
    void _onItemTapped(int index) {
    if (index != 3) {
      switch (index) {
        case 0:
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              transitionDuration: Duration(milliseconds: 200),
              pageBuilder: (context, animation, secondaryAnimation) =>
                  ExplorePage(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                const begin = Offset(-1.0, 0.0); // Slide from left
                const end = Offset.zero;
                const curve = Curves.easeInOut;

                final tween = Tween(begin: begin, end: end)
                    .chain(CurveTween(curve: curve));
                return SlideTransition(
                    position: animation.drive(tween), child: child);
              },
            ),
          );
          break;
        case 1:
          // Already on My Certificates page
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              transitionDuration: Duration(milliseconds: 200),
              pageBuilder: (context, animation, secondaryAnimation) =>
                  AddEvent(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                const begin = Offset(-1.0, 0.0); // Slide from left
                const end = Offset.zero;
                const curve = Curves.easeInOut;

                final tween = Tween(begin: begin, end: end)
                    .chain(CurveTween(curve: curve));
                return SlideTransition(
                    position: animation.drive(tween), child: child);
              },
            ),
          );
          break;
        case 2:
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              transitionDuration: Duration(milliseconds: 200),
              pageBuilder: (context, animation, secondaryAnimation) =>
                  CompletedList(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                const begin = Offset(-1.0, 0.0); // Slide from right
                const end = Offset.zero;
                const curve = Curves.easeInOut;

                final tween = Tween(begin: begin, end: end)
                    .chain(CurveTween(curve: curve));
                return SlideTransition(
                    position: animation.drive(tween), child: child);
              },
            ),
          );
          break;
        case 3:
          
          break;
      }
    }
  }


    // 🔧 Handle Bottom Navigation
    // void _onItemTapped(int index) {
    //   switch (index) {
    //     case 0:
    //       Navigator.pushReplacement(
    //           context, MaterialPageRoute(builder: (context) => ExplorePage()));
    //       break;
    //     case 1:
    //       Navigator.pushReplacement(
    //           context, MaterialPageRoute(builder: (context) => Live()));
    //       break;
    //     case 2:
    //       Navigator.pushReplacement(
    //           context, MaterialPageRoute(builder: (context) => AddEventApp()));
    //       break;
    //     case 3:
    //       Navigator.pushReplacement(context,
    //           MaterialPageRoute(builder: (context) => const CompletedList()));
    //       break;
    //     case 4:
    //       Navigator.pushReplacement(context,
    //           MaterialPageRoute(builder: (context) => const ProfilePage()));
    //       break;
    //   }
    // }

    return WillPopScope(
      onWillPop: () async {
        // Navigate to the ExplorePage instead of closing the app
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => ExplorePage()),
        );
        return true; // Prevent the default back button action
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: Text('Your Profile'),
          centerTitle: true,
          automaticallyImplyLeading: false, // Removes the back button
           backgroundColor: Color(0xff5a7ccf), // Themed AppBar background
        foregroundColor: Colors.black,
        ),
        body: _isLoading
            ? Center(child: ShimmerNotificationItem())
            : SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      Stack(
                        children: [
                          CircleAvatar(
                            radius: avatarRadius,
                            backgroundImage: _profileImage != null
                                ? FileImage(_profileImage!)
                                : (profilePicURL != null
                                        ? NetworkImage(profilePicURL!)
                                        : AssetImage('assets/images/code1.png'))
                                    as ImageProvider,
                          ),
                          if (_isEditing)
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: GestureDetector(
                                onTap: _pickImage,
                                child: CircleAvatar(
                                  radius: avatarRadius * 0.28,
                                  backgroundColor:
                                      Theme.of(context).primaryColor,
                                  child: Icon(Icons.edit, color: Colors.white),
                                ),
                              ),
                            ),
                        ],
                      ),

                      //SizedBox(height: 20),
                      _buildEditableTextField('Name', nameController,
                          fontSize: fieldFontSize,
                          focusNode: _nameFocusNode,
                          isName: true),

                      _buildBranchDropdown(fieldFontSize),

                      _buildEditableTextField('ZPRN', zprnController,
                          fontSize: fieldFontSize,
                          focusNode: _zprnFocusNode,
                          isEditable: false),

                      // Email field (non-editable)
                      /*TextFormField(
                        controller: emailController,
                        enabled: false, // Makes this field non-editable
                        decoration: InputDecoration(
                          labelText: 'Email',
                          labelStyle: TextStyle(
                              fontSize: 16), // Consistent label font size
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: EdgeInsets.symmetric(
                              vertical: 12, horizontal: 16), // Same padding
                        ),
                        style: TextStyle(fontSize: 16), // Consistent text style
                      ),*/

                      _buildEditableTextField('Email', emailController,
                          fontSize: fieldFontSize,
                          isEmail: true,
                          focusNode: _emailFocusNode,
                          isEditable: false),

                      _buildEditableTextField(
                          'Phone Number', phoneNumberController,
                          fontSize: fieldFontSize,
                          focusNode: _phoneNumberFocusNode,
                          isPhone: true),
                      // SizedBox(height: 20),

                      _buildEditableTextField('Address', addressController,
                          fontSize: fieldFontSize,
                          focusNode: _addressFocusNode),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                  horizontal: screenWidth * 0.02),
                              child: ElevatedButton(
                                onPressed: () {
                                  if (_isEditing) {
                                    _saveProfile(); // Save the profile when editing is true
                                  } else {
                                    _toggleEdit(); // Enter edit mode when not editing
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  backgroundColor: Color(0xff5a7ccf),
                                ),
                                child: Text(
                                  _isEditing ? "Save Profile" : "Edit Profile",
                                  style: TextStyle(
                                      fontSize: fieldFontSize,
                                      color: Colors.white),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: () async {
                          await _logout(
                              context); // Call the async _logout function
                        },
                        child:
                            Text('Logout', style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                ),
              ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (int index) {
            setState(() {
              _selectedIndex = index;
            });
            _onItemTapped(index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            // NavigationDestination(
            //   icon: Icon(Icons.qr_code_scanner_outlined),
            //   selectedIcon: Icon(Icons.qr_code_scanner),
            //   label: 'QR Scanner',
            // ),
            NavigationDestination(
              icon: Icon(Icons.event_note_outlined),
              selectedIcon: Icon(Icons.event_note),
              label: 'Add Event',
            ),
            NavigationDestination(
              icon: Icon(Icons.history), // More appropriate for "Past Events"
              selectedIcon: Icon(Icons.history_edu),
              label: 'Past Events',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
          height: 70,
          indicatorColor: Color(0xffb1c8f2),
          backgroundColor: Theme.of(context).colorScheme.surface,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        ),
      ),
    );
  }
}



class ShimmerNotificationItem extends StatelessWidget {
  const ShimmerNotificationItem({super.key});

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final screenWidth = screenSize.width;
    final screenHeight = screenSize.height;

    return SingleChildScrollView(
        child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        children: [
          SizedBox(height: screenHeight * 0.03),

          // Shimmer Circle
          Shimmer.fromColors(
            baseColor: Colors.grey.shade300,
            highlightColor: Colors.grey.shade100,
            child: Container(
              height: screenWidth * 0.30,
              width: screenWidth * 0.30,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white, // This color is overridden by shimmer
              ),
            ),
          ),

          SizedBox(height: 24),

          // Shimmer Lines
          Shimmer.fromColors(
            baseColor: Colors.grey.shade300,
            highlightColor: Colors.grey.shade100,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.generate(11, (index) {
                double height = 60;
                double width = screenWidth;
                double borderRadius = 10;

                if (index == 9 || index == 10) {
                  width = (index == 9) ? 150 : 100;
                  height = (index == 9) ? 40 : 35;
                  borderRadius = 30;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Center(
                      child: Container(
                        height: height,
                        width: width,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(borderRadius),
                        ),
                        child: Center(
                          child: Container(
                            height: 10,
                            width: width * 0.5,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200, // Visible shimmer line
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                } else {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Container(
                      height: height,
                      width: width,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(borderRadius),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            height: 12,
                            width: width * 0.5,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200, // Visible shimmer line
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }
              }),
            ),
          ),
        ],
      ),
        ),
    );
  }
}