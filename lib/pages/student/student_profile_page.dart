import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shimmer/shimmer.dart';
import 'dart:io';
import 'student_dashboard.dart';
import 'my_certificates_page.dart';
import 'my_events_page.dart';
import 'notifications_page.dart';
import 'student_login.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Add shared_preferences import
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:image_cropper/image_cropper.dart';



class StudentProfilePage extends StatefulWidget {
  const StudentProfilePage({super.key});

  @override
  _ProfilePageState createState() => _ProfilePageState();
}

class _ProfilePageState extends State<StudentProfilePage> {
  int _selectedIndex = 4;
  final ImagePicker _picker = ImagePicker();
  File? _profileImage;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final TextEditingController nameController = TextEditingController();
  final TextEditingController zprnController = TextEditingController();
  final TextEditingController rollNoController = TextEditingController();
  final TextEditingController divisionController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneNumberController = TextEditingController();
  String? profilePicURL;

  final FocusNode _nameFocusNode = FocusNode();
  final FocusNode _zprnFocusNode = FocusNode();
  final FocusNode _rollNoFocusNode = FocusNode();
  final FocusNode _addressFocusNode = FocusNode();
  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _phoneNumberFocusNode = FocusNode();

  String? _selectedBranch;
  String? _selectedYear;
  String? _selectedDivision;
  final List<String> _divisions = ["A", "B", "C", "D"];
  final List<String> _branches = [
    'Computer Engineering',
    'Information Technology',
    'Electrical Engineering',
    'Mechanical Engineering',
    'Civil Engineering',
    'Electronics Engineering'
  ];

  final List<String> _years = [
    'First Year',
    'Second Year',
    'Third Year',
    'Fourth Year'
  ];

  bool _isEditing = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchStudentData();
    if (profilePicURL != null && profilePicURL!.isNotEmpty) {
      precacheImage(NetworkImage(profilePicURL!), context);
    }
  }

  void _fetchStudentData() async {
    User? user = _auth.currentUser;
    if (user == null) {
      print("User not logged in");
      return;
    }

    String userEmail = user.email ?? "";
    print("Fetching data for user with email: $userEmail");

    try {
      // Query the students collection to find the document with matching Email
      QuerySnapshot studentQuery = await _firestore
          .collection('students')
          .where('Email', isEqualTo: userEmail)
          .limit(1)
          .get();

      if (studentQuery.docs.isEmpty) {
        print("No student document found for email: $userEmail");
        setState(() => _isLoading = false);
        return;
      }

      DocumentSnapshot studentSnapshot = studentQuery.docs.first;
      String studentDocId = studentSnapshot.id; // Get the document ID
      print("Student document found with ID: $studentDocId");

      // Now, fetch the Profile document dynamically
      QuerySnapshot profileQuery = await _firestore
          .collection('students')
          .doc(studentDocId)
          .collection('Profile')
          .limit(1)
          .get();

      setState(() {
        emailController.text = studentSnapshot['Email'] ?? '';
        zprnController.text = studentSnapshot['ZPRN'] ?? '';
      });

      // print("Email Fetched Succesfully: ${studentDocId.studentSnapshot['Email']}");

      if (profileQuery.docs.isEmpty) {
        print("Profile document not found for student ID: $studentDocId");
        setState(() => _isLoading = false);
        return;
      }

      DocumentSnapshot profileDoc = profileQuery.docs.first;
      var profileData = profileDoc.data() as Map<String, dynamic>;

      setState(() {
        nameController.text = profileData['Name'] ?? '';
        phoneNumberController.text = profileData['Contact'] ?? '';
        rollNoController.text = profileData['Roll Number'] ?? '';
        _selectedDivision = profileData['Division'];
        addressController.text = profileData['Address'] ?? '';
        _selectedBranch = profileData['Branch'];
        _selectedYear = profileData['Year'];
        profilePicURL =
        profileData['ProfilePicURL']; // Store the profile image URL
        _isLoading = false;
      });

      print("Data successfully loaded!");
    } catch (e) {
      print("Error fetching student data: $e");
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


        // Fetch student document based on ZPRN
        QuerySnapshot studentQuery = await _firestore
            .collection('students')
            .where('ZPRN', isEqualTo: zprnController.text)
            .limit(1)
            .get();

        if (studentQuery.docs.isEmpty) {
          // If no student document is found for the ZPRN, show an error
          print("No student document found for ZPRN: ${zprnController.text}");
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('No student found for this ZPRN.')));
          return;
        }

        DocumentSnapshot studentSnapshot = studentQuery.docs.first;
        String studentDocQueryId = studentSnapshot.id;

        // Fetching email and ZPRN from the student document (these are non-editable)
        String email = studentSnapshot['Email'];
        String zprn = studentSnapshot['ZPRN'];

        // Fill in email and ZPRN fields, but don't allow editing them
        emailController.text = email;
        zprnController.text = zprn;

        // Fetch profile document for the current student user
        QuerySnapshot profileQuery = await _firestore
            .collection('students')
            .doc(studentDocQueryId)
            .collection('Profile')
            .limit(1)
            .get();

        if (profileQuery.docs.isEmpty) {
          // If no profile document exists, create a new one for the user
          Map<String, dynamic> profileData = {
            'Name': nameController.text,
            'Contact': phoneNumberController.text,
            'Year': _selectedYear,
            'Roll Number': rollNoController.text,
            'Division': _selectedDivision,
            'Address': addressController.text,
            'ProfilePicURL': profilePicURL ?? '',
            'Branch': _selectedBranch,
          };

          await _firestore
              .collection('students')
              .doc(studentDocQueryId)
              .collection('Profile')
              .doc('Profile') // Always set the document name to "Profile"
              .set(profileData, SetOptions(merge: true)); // Merge to avoid overwriting everything

          // If the profile image is selected, upload and store the URL
          if (_profileImage != null) {
            String? imageUrl = await _uploadProfileImage();
            if (imageUrl != null) {
              await _firestore
                  .collection('students')
                  .doc(studentDocQueryId)
                  .collection('Profile')
                  .add({
                'ProfilePicURL': imageUrl,
              });
            }
          }
        } else {
          // If the profile document exists, update it with the new information
          DocumentSnapshot profileSnapshot = profileQuery.docs.first;
          String profileDocId = profileSnapshot.id;

          Map<String, dynamic> updatedData = {
            'Name': nameController.text,
            'Contact': phoneNumberController.text,
            'Year': _selectedYear,
            'Branch':_selectedBranch,
            'Roll Number': rollNoController.text,
            'Division': _selectedDivision,
            'Address': addressController.text,
            'ProfilePicURL': profilePicURL ?? '',
          };

          await _firestore
              .collection('students')
              .doc(studentDocQueryId)
              .collection('Profile')
              .doc(profileDocId)
              .update(updatedData); // Update profile document

          // If the profile image is selected, upload and update the profile image URL
          if (_profileImage != null) {
            String? imageUrl = await _uploadProfileImage();
            if (imageUrl != null) {
              await _firestore
                  .collection('students')
                  .doc(studentDocQueryId)
                  .collection('Profile')
                  .doc(profileDocId)
                  .update({
                'ProfilePicURL': imageUrl,
              });
            }
          }
        }
        // Show success Snackbar after profile is saved or updated
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Profile Saved Successfully')),
        );
      } catch (e) {
        print("Error updating profile: $e");
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error updating profile.')));
      }

      _toggleEdit(); // Toggle editing state to false (finish editing)
    }
  }


  Future<String?> _uploadProfileImage() async {
    try {
    // Compress the image before uploading
      var result = await FlutterImageCompress.compressWithFile(
      _profileImage!.absolute.path,
      minWidth: 500, // Minimum width after compression
      minHeight: 500, // Minimum height after compression
      quality: 70, // Quality of the image (0 to 100)
      rotate: 0, // Rotate image (0 means no rotation)
      );

      if (result == null) {
      print("Image compression failed.");
      return null;
      }
      // Create a new file from the compressed image data
      final compressedFile = File('${(await getTemporaryDirectory()).path}/temp_compressed.jpg')
        ..writeAsBytesSync(result);
      // Upload image to Firebase Storage
      String fileName = DateTime.now().millisecondsSinceEpoch.toString();
      var storageRef =
      FirebaseStorage.instance.ref().child("profile_pics/$fileName");
      await storageRef.putFile(compressedFile);
      // Get the download URL
      String downloadUrl = await storageRef.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      print("Error uploading profile image: $e");
      return null;
    }
  }

  // Method to log out the user and clear SharedPreferences
  Future<void> _logout() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('isStudentLoggedIn');

    await FirebaseAuth.instance.signOut();

    try {
      await FirebaseAuth.instance.signOut();
      // After logging out, navigate back to the login page
      Navigator.pushReplacementNamed(context, '/login'); // Adjust to your login route
    } catch (e) {
      // Handle error
      print("Sign-out error: $e");
    }
  }

  Future<void> _pickImage() async {
    if (!_isEditing) return; // Only pick an image if in edit mode

    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _profileImage = File(pickedFile.path); // Update profileImage directly
      });
    }
  }
  void _onNavItemTapped(int index) {
    if (index != 3) {
      switch (index) {
        case 0:
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              transitionDuration: Duration(milliseconds: 200),
              pageBuilder: (context, animation, secondaryAnimation) => StudentDashboard(),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                const begin = Offset(-1.0, 0.0); // Slide from left
                const end = Offset.zero;
                const curve = Curves.easeInOut;

                final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
                return SlideTransition(position: animation.drive(tween), child: child);
              },
            ),
          );
          break;
        case 1:
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              transitionDuration: Duration(milliseconds: 200),
              pageBuilder: (context, animation, secondaryAnimation) => MyCertificatesPage(),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                const begin = Offset(-1.0, 0.0); // Slide from left
                const end = Offset.zero;
                const curve = Curves.easeInOut;

                final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
                return SlideTransition(position: animation.drive(tween), child: child);
              },
            ),
          );
          break;
        case 2:
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              transitionDuration: Duration(milliseconds: 200),
              pageBuilder: (context, animation, secondaryAnimation) => MyEventsPage(),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                const begin = Offset(-1.0, 0.0); // Slide from left
                const end = Offset.zero;
                const curve = Curves.easeInOut;

                final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
                return SlideTransition(position: animation.drive(tween), child: child);
              },
            ),
          );
          break;
      }
    }
  }
  Future<bool> _onWillPop() async {
    setState(() {
      _selectedIndex = 0;
    });
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: Duration(milliseconds: 200),
        pageBuilder: (context, animation, secondaryAnimation) => StudentDashboard(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(-1.0, 0.0); // Slide from left
          const end = Offset.zero;
          const curve = Curves.easeInOut;

          final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          return SlideTransition(position: animation.drive(tween), child: child);
        },
      ),
    );
    return false;
  }

  Widget _buildEditableTextField(String label, TextEditingController controller, {required double fontSize, bool isEmail = false, required FocusNode focusNode,bool isPhone = false, bool isName = false, bool isEditable = true}) {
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
          labelStyle: TextStyle(color: (focusNode.hasFocus || !isEmpty)
              ? Color(0xff5a7ccf)
              : Colors.black),
          border: OutlineInputBorder(),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Color(0xff5a7ccf), width: 2.0),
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
                color: _selectedBranch == null ? Colors.black : Color(0xff5a7ccf),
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
                hint: Text('Select your branch', style: TextStyle(fontSize: fontSize)),
                isExpanded: true,
                items: _branches.map((String branch) {
                  return DropdownMenuItem<String>(
                    value: branch,
                    child: Text(branch, style: TextStyle(fontSize: fontSize)),
                  );
                }).toList(),
                onChanged: _isEditing
                    ? (String? newValue) {
                  setState(() {
                    _selectedBranch = newValue;
                    state.didChange(newValue); // 🔹 Update validation state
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


  Widget _buildYearDropdown(double fontSize) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.0),
      child: FormField<String>(
        validator: (value) {
          if (_selectedYear == null || _selectedYear!.trim().isEmpty) {
            return 'Please select a year of study'; // Only show error if it's actually empty
          }
          return null;
        },
        builder: (FormFieldState<String> state) {
          return InputDecorator(
            decoration: InputDecoration(
              labelText: 'Year of Study',
              labelStyle: TextStyle(
                color: _selectedYear == null ? Colors.black : Color(0xff5a7ccf),
              ),
              border: OutlineInputBorder(),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Color(0xff5a7ccf), width: 2.0),
              ),
              errorText: state.errorText, // Display error message
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedYear,
                hint: Text('Select your year of study', style: TextStyle(fontSize: fontSize)),
                isExpanded: true,
                items: _years.map((String year) {
                  return DropdownMenuItem<String>(
                    value: year,
                    child: Text(year, style: TextStyle(fontSize: fontSize)),
                  );
                }).toList(),
                onChanged: _isEditing
                    ? (String? newValue) {
                  setState(() {
                    _selectedYear = newValue;
                    state.didChange(newValue); // 🔹 Update validation state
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

  Widget _buildDivisionDropdown(double fontSize) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.0),
      child: FormField<String>(
        validator: (value) {
          if (_selectedDivision == null || _selectedDivision!.trim().isEmpty) {
            return 'Please select a branch'; // Only show error if it's actually empty
          }
          return null;
        },
        builder: (FormFieldState<String> state) {
          return InputDecorator(
            decoration: InputDecoration(
              labelText: 'Division',
              labelStyle: TextStyle(
                color: _selectedDivision == null ? Colors.black : Color(0xff5a7ccf),
              ),
              border: OutlineInputBorder(),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Color(0xff5a7ccf), width: 2.0),
              ),
              errorText: state.errorText, // Display error message
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedDivision,
                hint: Text('Select your division', style: TextStyle(fontSize: fontSize)),
                isExpanded: true,
                items: _divisions.map((String division) {
                  return DropdownMenuItem<String>(
                    value: division,
                    child: Text(division, style: TextStyle(fontSize: fontSize)),
                  );
                }).toList(),
                onChanged: _isEditing
                    ? (String? newValue) {
                  setState(() {
                    _selectedDivision = newValue;
                    state.didChange(newValue); // 🔹 Update validation state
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

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double screenHeight = MediaQuery.of(context).size.height;
    double avatarRadius = screenWidth * 0.15;
    double fieldFontSize = screenWidth * 0.04;

    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: Text('Your Profile'),
          centerTitle: true,
          automaticallyImplyLeading: false, // This removes the back arrow
          backgroundColor: Color(0xff5a7ccf),
        ),
        body: _isLoading
          ? ListView.builder(
          itemCount: 1,
          itemBuilder: (context, index) => const ShimmerNotificationItem(),
           )
          : Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.05),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(height: screenHeight * 0.03), // Add space here (height adjusted based on screen height)

                    Stack(
                      children: [
                        ClipOval(
                          child: CircleAvatar(
                            radius: avatarRadius,
                            backgroundImage: _profileImage != null
                                ? FileImage(_profileImage!) // Show locally selected image
                                : (profilePicURL != null && profilePicURL!.isNotEmpty
                                ? NetworkImage(profilePicURL!) // Load from Firebase
                                : AssetImage('assets/images/placeholder.png') as ImageProvider), // Fallback image
                            backgroundColor: Colors.grey[200],
                          ),
                        ),
                        if (_isEditing) // Show edit icon only when editing
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: GestureDetector(
                              onTap: _pickImage,
                              child: CircleAvatar(
                                radius: avatarRadius * 0.28,
                                backgroundColor: Colors.black,
                                child: Icon(Icons.camera_alt, color: Colors.white, size: avatarRadius * 0.28),
                              ),
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: screenHeight * 0.02), // Space between avatar and profile fields
                    _buildEditableTextField('Name', nameController, fontSize: fieldFontSize, focusNode: _nameFocusNode, isName: true),
                    _buildEditableTextField('ZPRN', zprnController, fontSize: fieldFontSize, focusNode: _zprnFocusNode, isEditable: false),
                    _buildBranchDropdown(fieldFontSize),
                    _buildYearDropdown(fieldFontSize),
                    _buildDivisionDropdown(fieldFontSize),
                    _buildEditableTextField('Roll Number (eg:B213003)', rollNoController, fontSize: fieldFontSize, focusNode: _rollNoFocusNode),
                    _buildEditableTextField('Address', addressController, fontSize: fieldFontSize, focusNode: _addressFocusNode),
                    _buildEditableTextField('Email', emailController, fontSize: fieldFontSize, isEmail: true, focusNode: _emailFocusNode,isEditable: false),
                    _buildEditableTextField('Phone Number', phoneNumberController, fontSize: fieldFontSize, focusNode: _phoneNumberFocusNode, isPhone: true),
                    SizedBox(height: screenHeight * 0.03),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.25),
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
                                backgroundColor: Color(0xff000000),
                              ),
                              child: Text(
                                _isEditing ? "Save Profile" : "Edit Profile",
                                style: TextStyle(fontSize: fieldFontSize, color: Colors.white),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: screenHeight * 0.01), // Space before logout
                    OutlinedButton(
                      onPressed: _logout,
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.red), // Border color
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30), // Rounded corners
                        ),
                      ),
                      child: Text(
                        'Logout',
                        style: TextStyle(
                          color: Colors.red, // Text color
                          fontSize: fieldFontSize + 1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: 3,
          onDestinationSelected: _onNavItemTapped,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.list_alt_outlined),
              selectedIcon: Icon(Icons.list_alt),
              label: 'My Certificates',
            ),
            NavigationDestination(
              icon: Icon(Icons.event_outlined),
              selectedIcon: Icon(Icons.event),
              label: 'My Events',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline), // Outline icon for unselected state
              selectedIcon: Icon(Icons.person), // Filled icon for selected state
              label: 'Profile', // Label changed to "Profile"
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

    return Padding(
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
    );
  }
}