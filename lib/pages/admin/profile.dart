import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:eventify/config/routes.dart';
import 'package:eventify/pages/admin/admin_dashboard.dart';
import 'package:eventify/pages/shared/login_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Add shared_preferences import

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  _ProfilePageState createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final int _selectedIndex = 4;
  final ImagePicker _picker = ImagePicker();
  File? _profileImage;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Faculty fields
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneNumberController = TextEditingController();
  final TextEditingController zprnController = TextEditingController();
  final TextEditingController addressController = TextEditingController();

  String? profilePicURL;
  String? _selectedBranch;

  bool _isEditing = false;
  bool _isLoading = true;

  final FocusNode _nameFocusNode = FocusNode();
  final FocusNode _zprnFocusNode = FocusNode();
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

  // Defining the specific theme colors as requested
  static const Color _baseBlue = Color(0xff5a7ccf);
  static const Color _lighterBlue = Color(0xff8a9eef);
  static const Color _darkerBlue = Color(0xff4663b8);
  static const Color _softPurple = Color(0xff7a68d9);
  static const Color _pastelLightBlue = Color(0xffa1b8ff);
  static const Color _veryLightBlue = Color(0xffdbe4ff);

  // General text/border colors for consistency
  static const Color _whiteText = Colors.white;
  static const Color _blackText = Colors.black;
  static const Color _greyBorder = Colors.grey;
  static const Color _redError = Colors.red;

  @override
  void initState() {
    super.initState();
    _fetchFacultyData();
    if (profilePicURL != null && profilePicURL!.isNotEmpty) {
      precacheImage(NetworkImage(profilePicURL!), context);
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneNumberController.dispose();
    zprnController.dispose();
    addressController.dispose();
    _nameFocusNode.dispose();
    _zprnFocusNode.dispose();
    _addressFocusNode.dispose();
    _emailFocusNode.dispose();
    _phoneNumberFocusNode.dispose();
    super.dispose();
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
      String facultyDocId = facultySnapshot.id;
      print("Faculty document found with ID: $facultyDocId");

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
        profilePicURL = profileData['ProfilePicURL'];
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
      if (_formKey.currentState!.validate()) {
        setState(() {
          _isEditing = false;
        });
      }
    } else {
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
        QuerySnapshot facultyQuery = await _firestore
            .collection('faculties')
            .where('Email', isEqualTo: user.email)
            .limit(1)
            .get();

        if (facultyQuery.docs.isEmpty) {
          print("No faculty document found for email: ${user.email}");
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('No faculty found for this user.')));
          return;
        }

        DocumentSnapshot facultySnapshot = facultyQuery.docs.first;
        String facultyDocQueryId = facultySnapshot.id;

        String email = facultySnapshot['Email'];
        String zprn = facultySnapshot['ZPRN'];

        QuerySnapshot profileQuery = await _firestore
            .collection('faculties')
            .doc(facultyDocQueryId)
            .collection('Profile')
            .limit(1)
            .get();

        String? imageUrl;
        if (_profileImage != null) {
          imageUrl = await _uploadProfileImage();
        }

        Map<String, dynamic> profileData = {
          'Name': nameController.text,
          'Contact': phoneNumberController.text,
          'Department': _selectedBranch ?? departments.first,
          'Address': addressController.text,
          'ProfilePicURL': imageUrl ?? profilePicURL ?? '',
          'Email': email,
          'ZPRN': zprn,
        };

        if (profileQuery.docs.isEmpty) {
          await _firestore
              .collection('faculties')
              .doc(facultyDocQueryId)
              .collection('Profile')
              .add(profileData);
        } else {
          DocumentSnapshot profileSnapshot = profileQuery.docs.first;
          String profileDocId = profileSnapshot.id;

          await _firestore
              .collection('faculties')
              .doc(facultyDocQueryId)
              .collection('Profile')
              .doc(profileDocId)
              .update(profileData);
        }
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profile updated successfully!')));
      } catch (e) {
        print("Error updating profile: $e");
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Error updating profile.')));
      }

      _toggleEdit(); // Finish editing
    }
  }

  Future<String?> _uploadProfileImage() async {
    try {
      String fileName = DateTime.now().millisecondsSinceEpoch.toString();
      var storageRef =
          FirebaseStorage.instance.ref().child("profile_pics/$fileName");
      await storageRef.putFile(_profileImage!);

      String downloadUrl = await storageRef.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      print("Error uploading profile image: $e");
      return null;
    }
  }

  Future<void> _logout(BuildContext context) async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', false);

      await FirebaseAuth.instance.signOut();

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const LoginPage(),
        ),
        ModalRoute.withName(AppRoutes.login),
      );
    } catch (e) {
      print("Sign-out error: $e");
    }
  }

  Future<void> _pickImage() async {
    if (!_isEditing) return;

    final XFile? pickedFile =
        await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _profileImage = File(pickedFile.path);
      });
    }
  }

  Widget _buildBranchDropdown(double fontSize) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: FormField<String>(
        validator: (value) {
          if (_selectedBranch == null || _selectedBranch!.trim().isEmpty) {
            return 'Please select a branch';
          }
          return null;
        },
        builder: (FormFieldState<String> state) {
          return InputDecorator(
            decoration: InputDecoration(
              labelText: 'Branch',
              labelStyle: TextStyle(
                color: (state.hasError ||
                        _selectedBranch == null ||
                        _selectedBranch!.isEmpty)
                    ? _blackText
                    : _baseBlue, // Use baseBlue when focused or has value
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: _greyBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                    color: _baseBlue,
                    width: 2.0), // Use baseBlue for focused border
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: _greyBorder),
              ),
              errorText: state.errorText,
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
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
                          state.didChange(newValue);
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
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        enabled: _isEditing && isEditable,
        style: TextStyle(fontSize: fontSize),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
              color: (focusNode.hasFocus || !isEmpty)
                  ? _baseBlue // Use baseBlue when focused or has text
                  : _blackText), // Default label color
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: _greyBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(
                color: _baseBlue,
                width: 2.0), // Use baseBlue for focused border
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: _greyBorder),
          ),
          contentPadding:
              const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
        ),
        cursorColor: _baseBlue, // Cursor color
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Please enter a value';
          }

          if (isPhone) {
            if (!RegExp(r'^\d{10}$').hasMatch(value)) {
              return 'Please enter a valid 10-digit phone number';
            }
          }

          if (isName) {
            if (!RegExp(r'^[A-Za-z]+(?: [A-Za-z]+){1,2}$').hasMatch(value)) {
              return 'Please enter a valid name (First Name / Middle Name / Surname)';
            }
          }

          if (isEmail) {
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
    double avatarRadius = screenWidth * 0.15;
    double fieldFontSize = screenWidth * 0.04;

    return WillPopScope(
      onWillPop: () async {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const AdminDashboard()),
        );
        return true;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Your Profile',
            style: TextStyle(color: _whiteText), // AppBar title color
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const AdminDashboard()),
            ),
          ),
          centerTitle: true,
          automaticallyImplyLeading: false,
          backgroundColor: _baseBlue, // AppBar background color
        ),
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(
                    color: _baseBlue)) // Loading indicator color
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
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
                                : (profilePicURL != null &&
                                            profilePicURL!.isNotEmpty
                                        ? NetworkImage(profilePicURL!)
                                        : const AssetImage(
                                            'assets/images/code1.png'))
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
                                      _baseBlue, // Edit icon background
                                  child: const Icon(Icons.edit,
                                      color: _whiteText), // Edit icon color
                                ),
                              ),
                            ),
                        ],
                      ),
                      _buildEditableTextField('Name', nameController,
                          fontSize: fieldFontSize,
                          focusNode: _nameFocusNode,
                          isName: true),
                      _buildBranchDropdown(fieldFontSize),
                      _buildEditableTextField('ZPRN', zprnController,
                          fontSize: fieldFontSize,
                          focusNode: _zprnFocusNode,
                          isEditable: false),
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
                                    _saveProfile();
                                  } else {
                                    _toggleEdit();
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  backgroundColor:
                                      _baseBlue, // Button background color
                                ),
                                child: Text(
                                  _isEditing ? "Save Profile" : "Edit Profile",
                                  style: TextStyle(
                                      fontSize: fieldFontSize,
                                      color: _whiteText), // Button text color
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: () async {
                          await _logout(context);
                        },
                        child: const Text('Logout',
                            style: TextStyle(
                                color: _redError)), // Logout button color
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
