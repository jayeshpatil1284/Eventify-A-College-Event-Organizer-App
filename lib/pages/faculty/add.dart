//add.dart

import 'package:eventify/pages/faculty/SkeletonLoader.dart';
import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:path/path.dart' as p;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

// Import your themed CustomBottomNavigationBar
import 'completed_list.dart';
import 'editEventPage.dart';
import 'explorePage.dart';
import 'profile_page.dart';

// --- Theme Colors Definition ---
// Ideally, these would be in a separate global theme file (e.g., 'app_theme.dart')
// and accessed via Theme.of(context).colorScheme.
// For this example, they are defined here for direct use within this file.
const Color primaryBlue =
Color(0xff5a7ccf); // A shade of blue, leaning towards purple-blue.
const Color lighterBlue = Color(
    0xff8a9eef); // A lighter, slightly more desaturated blue, also with a hint of purple.
const Color darkerBlue = Color(0xff4663b8); // A darker, more saturated blue.
const Color vibrantPurple =
Color(0xff7a68d9); // A shade of purple, quite vibrant.
const Color pastelBlue =
Color(0xffa1b8ff); // A very light, somewhat pastel blue.
const Color veryLightBlue =
Color(0xffdbe4ff); // An extremely light, almost white, blue.
const Color desaturatedBlue = Color(0xffb1c8f2); // A light, desaturated blue.
// --- End Theme Colors Definition ---

class AddEventApp extends StatelessWidget {
  const AddEventApp({super.key});

  @override
  Widget build(BuildContext context) {
    // For Material 3, ensure your MaterialApp uses useMaterial3: true
    // and defines a ColorScheme that utilizes your theme colors.
    // This example assumes AddEventApp is wrapped by a MaterialApp elsewhere.
    // If not, you'd wrap this with MaterialApp and define theme properties there.
    return WillPopScope(
      onWillPop: () async {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const ExplorePage()),
        );
        return true; // Prevent the default back button action
      },
      child: const AddEvent(),
    );
  }
}

class AddEvent extends StatefulWidget {
  const AddEvent({super.key});

  @override
  State<AddEvent> createState() => _AddEventState();
}

class _AddEventState extends State<AddEvent> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ImagePicker _picker = ImagePicker();
  File? _selectedImage;
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _timeController = TextEditingController();
  final TextEditingController _organizedByController = TextEditingController();
  final TextEditingController _registrationEndDateController =
  TextEditingController();
  final TextEditingController _registrationEndTimeController =
  TextEditingController();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  String currentZPRN = ''; // Store the ZPRN for the current user
  String? currentName; // Variable to hold the Current Name of faculty
  bool _showingLoader = true;

  List<Map<String, dynamic>> _events = [];
  final bool _isEventUpdated =
  false; // Unused variable, consider removing if not needed.

  @override
  void initState() {
    super.initState();
    _getCurrentUserZPRN();
    fetchEvents();
    Future.delayed(Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _showingLoader = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _dateController.dispose();
    _locationController.dispose();
    _timeController.dispose();
    _organizedByController.dispose();
    _registrationEndDateController.dispose();
    _registrationEndTimeController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentUserZPRN() async {
    User? user = _auth.currentUser;
    if (user == null) {
      log("User not logged in");
      return;
    }

    String email = user.email ?? ''; // Get the email of the current user

    try {
      // Query to get the current user's ZPRN from the 'faculties' collection
      QuerySnapshot facultyQuery = await _firestore
          .collection('faculties')
          .where('Email', isEqualTo: email)
          .limit(1)
          .get();

      if (facultyQuery.docs.isEmpty) {
        log("No Faculty document found for email: $email"); // Use log for debugging
        return;
      }

      DocumentSnapshot facultySnapshot = facultyQuery.docs.first;
      String facultyDocId = facultySnapshot.id; // Get the faculty document ID
      log("Faculty document found with ID: $facultyDocId"); // Use log for debugging

      // Now, check if the Profile sub-collection exists dynamically using the facultyDocId
      QuerySnapshot profileQuery = await FirebaseFirestore.instance
          .collection('faculties')
          .doc(facultyDocId)
          .collection('Profile')
          .limit(1)
          .get();

      if (profileQuery.docs.isEmpty) {
        log("No Profile sub-collection found for faculty ID: $facultyDocId"); // Use log for debugging
        return;
      }

      DocumentSnapshot profileDoc = profileQuery.docs.first;
      var profileData = profileDoc.data() as Map<String, dynamic>;

      setState(() {
        currentName = profileData['Name'];
      });

      // It seems the ZPRN is also directly in the faculty document, not just profile
      if (facultyQuery.docs.isNotEmpty) {
        setState(() {
          currentZPRN = facultySnapshot['ZPRN'] ??
              ''; // Store the ZPRN of the current user
        });
        log("Fetched ZPRN: $currentZPRN"); // Use log for debugging
        log("Fetched Name: $currentName"); // Use log for debugging
      }

      log("Profile picture URL fetched successfully!"); // Use log for debugging
    } catch (e) {
      log("Error fetching profile picture: $e"); // Use log for debugging
    }
  }

  Future<void> fetchEvents() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        log("User not logged in"); // Use log for debugging
        if (mounted) {
          // Check if the widget is still in the tree before showing SnackBar
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("User not logged in")),
          );
        }
        return;
      }
      String userEmail = user.email ?? "";
      log("Fetching data for user with email: $userEmail"); // Use log for debugging

      // Fetch the ZPRN from the relevant collection (assuming 'faculties' or 'Users')
      QuerySnapshot facultyQuery = await FirebaseFirestore.instance
          .collection('faculties')
          .where('Email', isEqualTo: userEmail)
          .limit(1)
          .get();

      if (facultyQuery.docs.isEmpty) {
        log("No faculty document found for email: $userEmail to fetch ZPRN.");
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("User ZPRN not found.")),
          );
        }
        return;
      }

      DocumentSnapshot facultySnapshot = facultyQuery.docs.first;
      String? zprn = facultySnapshot['ZPRN'];

      if (zprn == null || zprn.isEmpty) {
        log("ZPRN is null or empty for user: $userEmail");
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("User ZPRN not available.")),
          );
        }
        return;
      }

      QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('Events')
          .where('ZPRN', isEqualTo: zprn)
          .get();

      DateTime now = DateTime.now();
      DateTime todayOnly = DateTime(now.year, now.month, now.day);

      List<Map<String, dynamic>> tempList = [];

      for (var eventDoc in querySnapshot.docs) {
        final data = eventDoc.data() as Map<String, dynamic>;

        String? dateStr = data['date'];

        if (dateStr != null) {
          try {
            DateTime eventDate = DateTime.parse(dateStr);
            DateTime eventOnly =
            DateTime(eventDate.year, eventDate.month, eventDate.day);

            // Skip if event date has passed
            if (eventOnly.isBefore(todayOnly)) continue;

            // Add only if valid future or today's event
            tempList.add({
              'id': eventDoc.id,
              'title': data['title'] ?? 'No Title',
              'description': data['description'] ?? 'No Description',
              'date': data['date'] ?? 'No Date',
              'location': data['location'] ?? 'No Location',
              'time': data['time'] ?? 'No Time',
              'organizedBy': data['organizedBy'] ?? 'No Organizer',
              'registrationEndDate':
              data['registrationEndDate'] ?? 'No Reg End Date',
              'registrationEndTime':
              data['registrationEndTime'] ?? 'No Reg End Time',
              'image': data['image'] ?? '',
              'ZPRN': data['ZPRN'] ?? '',
            });
          } catch (e) {
            print("Invalid date format in event: $dateStr");
          }
        }
      }

      setState(() {
        _events = tempList;
        log("Updated Events List: $_events"); // Use log for debugging
      });
    } catch (e) {
      log("Error fetching events: $e"); // Use log for debugging
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error fetching events: ${e.toString()}")),
        );
      }
    }
  }

  Future _pickImageFromGallery() async {
    final pickedImage = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedImage != null) {
      setState(() {
        _selectedImage = File(pickedImage.path);
      });
    }
  }

  Future<String> _uploadImage(File image) async {
    String fileName =
    p.basename(image.path); // Use p.basename to get just the file name
    Reference storageRef =
    FirebaseStorage.instance.ref().child('event_images/$fileName');
    UploadTask uploadTask = storageRef.putFile(image);
    await uploadTask; // Wait for the upload to complete
    return await storageRef.getDownloadURL();
  }

  Widget _buildTextField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextField(
        controller: controller,
        style: TextStyle(color: darkerBlue), // Themed text input color
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: primaryBlue), // Themed label
          floatingLabelStyle:
          TextStyle(color: darkerBlue), // Themed floating label
          border: OutlineInputBorder(
            // Material 3 style border
            borderRadius: BorderRadius.circular(12),
            borderSide:
            BorderSide(color: desaturatedBlue), // Themed default border
          ),
          focusedBorder: OutlineInputBorder(
            // Themed focused border
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
                color: primaryBlue, width: 2), // Stronger primary blue on focus
          ),
          enabledBorder: OutlineInputBorder(
            // Themed enabled border
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
                color: desaturatedBlue.withOpacity(
                    0.7)), // Lighter desaturated border when not focused
          ),
          contentPadding:
          const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          filled: true,
          fillColor: veryLightBlue.withOpacity(0.6), // Subtle themed fill
        ),
      ),
    );
  }

  void _showEventDetails(Map<String, dynamic> event, String eventId) async {
    // Wait for the result from the EditEventPage
    final bool? isUpdated = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: veryLightBlue, // Themed Scaffold background
          appBar: AppBar(
            title: const Text("Event Details"),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context),
              color: Colors.black, // Themed icon color
            ),
            backgroundColor: Color(0xff5a7ccf), // Themed AppBar background
            foregroundColor: Colors.black, // Themed text color for title
          ),
          floatingActionButton: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              FloatingActionButton(
                heroTag: 'edit',
                backgroundColor: primaryBlue, // Themed button color
                foregroundColor: Colors.white, // Themed icon color
                onPressed: () async {
                  // Pass the current event and eventId to the EditEventPage
                  final bool? updated = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => EditEventPage(
                        event: event,
                        eventId: eventId,
                      ),
                    ),
                  );

                  // If updated, refresh the event list
                  if (updated != null && updated) {
                    if (mounted) {
                      setState(() {
                        // Call the method to refresh the event list
                        fetchEvents();
                      });
                    }
                  }
                },
                child: const Icon(Icons.edit),
              ),
              const SizedBox(width: 10),
              FloatingActionButton(
                heroTag: 'delete',
                backgroundColor: vibrantPurple, // Themed deletion button
                foregroundColor: Colors.white, // Themed icon color
                onPressed: () async {
                  try {
                    // Verify the eventId is not null or empty
                    if (eventId.isNotEmpty) {
                      // Delete the event from Firestore
                      await _firestore
                          .collection(
                          'Events') // Changed from 'events' to 'Events'
                          .doc(eventId)
                          .delete();
                      log('Event deleted successfully'); // Use log for debugging
                      if (mounted) {
                        Navigator.pop(
                            context); // Close the details page after deletion
                      }
                      fetchEvents(); // Refresh event list after deletion
                    } else {
                      log('Event ID is null or empty'); // Use log for debugging
                    }
                  } catch (e) {
                    log('Error deleting event: $e'); // Use log for debugging
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content:
                            Text("Error deleting event: ${e.toString()}")),
                      );
                    }
                  }
                },
                child: const Icon(Icons.delete),
              ),
            ],
          ),
          body: SingleChildScrollView(
            child: Column(
              children: [
                _buildEventImage(event),
                const SizedBox(height: 20),
                _buildEventDetailsCard(event),
                const SizedBox(height: 20),
                _buildEventDescription(event),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );

    // If event was updated, refresh the event list
    if (isUpdated != null && isUpdated) {
      if (mounted) {
        setState(() {
          fetchEvents(); // Refresh the event list after an update
        });
      }
    }
  }

  Widget _buildEventImage(Map<String, dynamic> event) {
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
          child: Stack(
            children: [
              Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius:
                  BorderRadius.circular(12), // M3-like rounded corners
                ),
                color:
                veryLightBlue, // Themed card background for image container
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: FutureBuilder<ImageSize>(
                        // Specify generic type
                        // Fetch the image and calculate its size
                        future: _fetchImageSize(event['image']),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return Center(
                              child: CircularProgressIndicator(
                                  color:
                                  primaryBlue), // Themed loading indicator
                            );
                          }

                          if (snapshot.hasError) {
                            log("Error loading image: ${snapshot.error}"); // Log the error
                            return Center(
                              child: Icon(Icons.error,
                                  size: 50,
                                  color: vibrantPurple), // Themed error icon
                            );
                          }

                          // Get the image size from the snapshot
                          double imageHeight = snapshot.data?.height ??
                              200; // default height if failed to load
                          double imageWidth =
                              snapshot.data?.width ?? constraints.maxWidth;

                          // Adjust the height of the card based on the image aspect ratio
                          double cardHeight =
                              (imageHeight / imageWidth) * constraints.maxWidth;

                          return Container(
                            width: double.infinity,
                            height: cardHeight > 150
                                ? cardHeight
                                : 150, // Minimum height if image is too small
                            decoration: BoxDecoration(
                              image: event['image'] != null &&
                                  event['image'].isNotEmpty
                                  ? DecorationImage(
                                image: NetworkImage(event[
                                'image']), // Fetch image from URL
                                fit: BoxFit.cover,
                              )
                                  : null,
                            ),
                            child:
                            event['image'] == null || event['image'].isEmpty
                                ? Center(
                              child: Icon(Icons.image,
                                  size: 50,
                                  color:
                                  desaturatedBlue), // Themed placeholder icon
                            )
                                : null,
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        // darkerBlue.withOpacity(0.5),/ // Themed gradient start
                        // Colors.transparent, // Transparent end
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          bottom: 20,
          left: 30,
          child: Text(
            event['title'] ?? 'No Title',
            style: const TextStyle(
              color: Colors.white, // Keep white for contrast on dark gradient
              fontSize: 24,
              fontWeight: FontWeight.bold,
              shadows: [Shadow(blurRadius: 5, color: Colors.black54)],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEventDetailsCard(Map<String, dynamic> event) {
    String formatTimestamp(dynamic timestamp) {
      if (timestamp is Timestamp) {
        return DateFormat('dd/MM/yyyy').format(timestamp.toDate());
      }
      return timestamp?.toString() ?? 'No Date';
    }

    String formatList(List<dynamic>? list) {
      if (list == null || list.isEmpty) return 'N/A';
      return list.join(', ');
    }

    Map<String, String> branchShortForms = {
      'Computer Engineering': 'Comp',
      'Information Technology': 'IT',
      'Electrical Engineering': 'Elec',
      'Mechanical Engineering': 'Mech',
      'Civil Engineering': 'Civil',
      'Electronics Engineering': 'Entc',
      'Artificial Intelligence & Data Science': 'AI&DS',
      'Artificial Intelligence & Machine Learning': 'AI&ML',
      'Robotics & Automation': 'R&A',
    };

    String formatBranchList(List<dynamic>? list) {
      if (list == null || list.isEmpty) return 'N/A';
      return list
          .map((branch) => branchShortForms[branch] ?? branch)
          .join(', ');
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 5,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ),
        color: pastelBlue,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow(
                  Icons.calendar_today, "Date", formatTimestamp(event['date'])),
              _buildDetailRow(Icons.location_on, "Location",
                  event['location'] ?? 'No Location'),
              _buildDetailRow(
                  Icons.access_time, "Time", event['time'] ?? 'No Time'),
              _buildDetailRow(
                  Icons.person, "Organized By", event['organizedBy'] ?? 'N/A'),
              _buildDetailRow(Icons.event, "Registration End Date",
                  formatTimestamp(event['registrationEndDate'])),
              _buildDetailRow(Icons.access_time, "Registration End Time",
                  event['registrationEndTime'] ?? 'No Time'),
              _buildDetailRow(
                  Icons.school, "Year", formatList(event['selected_years'])),
              _buildDetailRow(Icons.engineering, "Branches",
                  formatBranchList(event['selected_branches'])),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEventDescription(Map<String, dynamic> event) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 5,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15)), // M3-like rounded corners
        color: pastelBlue, // Themed card background
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Event Description",
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black), // Themed title color
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: veryLightBlue, // Themed container background
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: darkerBlue.withOpacity(0.1), // Themed shadow color
                      blurRadius: 5,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Text(
                  event['description'] ?? 'No Description Available',
                  style: TextStyle(
                      fontSize: 16,
                      height: 1.5,
                      color: const Color.fromARGB(255, 28, 34, 52)
                          .withOpacity(0.8)), // Themed text color
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, dynamic value) {
    String displayValue;

    if (value is Timestamp) {
      displayValue = DateFormat('dd/MM/yyyy')
          .format(value.toDate()); // Convert Firestore Timestamp
    } else {
      displayValue = value?.toString() ?? 'N/A';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon,
              color: const Color.fromARGB(255, 19, 23, 33),
              size: 28), // Themed icon color
          const SizedBox(width: 10),
          Text(
            "$label: ",
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: const Color.fromARGB(255, 21, 24, 34)
                    .withOpacity(0.8)), // Themed label
          ),
          Expanded(
            child: Text(
              displayValue,
              style: TextStyle(
                  fontSize: 16,
                  color: const Color.fromARGB(255, 21, 24, 34)
                      .withOpacity(0.8)), // Themed value text
              // overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  void _onItemTapped(int index) {
    if (index != 1) {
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
                const begin = Offset(1.0, 0.0); // Slide from right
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
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              transitionDuration: Duration(milliseconds: 200),
              pageBuilder: (context, animation, secondaryAnimation) =>
                  ProfilePage(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                const begin = Offset(1.0, 0.0); // Slide from right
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
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    int selectedIndex = 1; // 🔧 Added index for bottom navigation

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
          Color.fromARGB(255, 144, 169, 245), // darker blue variant
          Color.fromARGB(255, 80, 121, 225), // base color
        ],
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
      ),

      // Blue to soft purple tint gradient (matching the purple hint)
      LinearGradient(
        colors: [
          Color(0xff5a7ccf), // base color
          Color.fromARGB(255, 179, 167, 243), // soft purple
        ],
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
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

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text("Add Events"),
        centerTitle: true,
        backgroundColor: Color(0xff5a7ccf), // Themed AppBar background
        foregroundColor: Colors.black, // Themed title text color
        elevation: 4, // M3 default elevation
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore.collection('Events').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData ||
              snapshot.connectionState == ConnectionState.waiting) {
            return const SkeletonLoader(); // Keep showing loader until real data comes
          }

          // Get the current user's ZPRN
          User? user = _auth.currentUser;
          if (user == null) {
            return Center(
              child: Text(
                "User not logged in.",
                style: TextStyle(color: darkerBlue.withOpacity(0.7)),
              ),
            );
          }

          var events = snapshot.data!.docs;

          // Filter events based on ZPRN and remove entries with missing data
          // var filteredEvents = events.where((eventDoc) {
          //   var event = eventDoc.data() as Map<String, dynamic>;
          //   String eventZPRN = event['ZPRN'] ?? '';
          //   String? title = event['title'];
          //   String? description = event['description'];

          //   return eventZPRN == currentZPRN &&
          //       title != null &&
          //       title.trim().isNotEmpty &&
          //       description != null &&
          //       description.trim().isNotEmpty;
          // }).toList();
          DateTime now = DateTime.now();

          var filteredEvents = events.where((eventDoc) {
            var event = eventDoc.data() as Map<String, dynamic>;

            String eventZPRN = event['ZPRN'] ?? '';
            String? title = event['title'];
            String? description = event['description'];
            String? dateStr = event['date'];

            // Skip if ZPRN, title, or description are invalid
            if (eventZPRN != currentZPRN ||
                title == null ||
                title.trim().isEmpty ||
                description == null ||
                description.trim().isEmpty) {
              return false;
            }

            // Skip past events
            if (dateStr != null) {
              try {
                DateTime eventDate = DateTime.parse(dateStr);

                // Normalize both to date-only (removes time part)
                DateTime eventOnly =
                DateTime(eventDate.year, eventDate.month, eventDate.day);
                DateTime nowOnly = DateTime.now();
                nowOnly = DateTime(nowOnly.year, nowOnly.month, nowOnly.day);

                if (eventOnly.isBefore(nowOnly)) {
                  return false; // Skip past events
                }
              } catch (e) {
                print("Invalid date format in event: $dateStr");
                return false; // Skip invalid dates
              }
            }

            return true;
          }).toList();

          if (filteredEvents.isEmpty) {
            if (_showingLoader) {
              return const SkeletonLoader(); // Show shimmer for 3 seconds
            } else {
              return const Center(
                child: Text(
                  "No event added",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey,
                  ),
                ),
              );
            }
          }

          return ListView.builder(
            padding: const EdgeInsets.all(10),
            itemCount: filteredEvents.length,
            itemBuilder: (context, index) {
              var event = filteredEvents[index].data() as Map<String, dynamic>;
              String eventId = filteredEvents[index].id;

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                elevation: 5,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                // color: cardGradients[index%5],
                child: Container(
                  decoration: BoxDecoration(
                    gradient: cardGradients[index % cardGradients.length],
                    borderRadius: BorderRadius.circular(15),
                  ),
                  padding: const EdgeInsets.all(8), // Optional padding
                  child: ListTile(
                    leading: event['image'] != null && event['image'].isNotEmpty
                        ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        event['image'],
                        width: 50,
                        height: 50,
                        fit: BoxFit.cover,
                      ),
                    )
                        : Icon(Icons.image, size: 50, color: desaturatedBlue),
                    title: Text(
                      event['title'],
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      event['description'],
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.black.withOpacity(0.8),
                      ),
                    ),
                    onTap: () => _showEventDetails(event, eventId),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            // You had a specific route here, I'll update it to use the bottom sheet
            context,
            MaterialPageRoute(
              builder: (context) => EditEventPage(event: {}), //
            ),
          );
        },
        backgroundColor:
        const Color.fromARGB(255, 81, 109, 181), // Themed FAB color
        foregroundColor: Colors.white, // Contrasting icon color
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)), // M3-like shape
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (int index) {
          setState(() {
            selectedIndex = index;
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
    );
  }

  Future<ImageSize> _fetchImageSize(String imageUrl) async {
    if (imageUrl.isEmpty) {
      return ImageSize(200, 200); // Default size if no image URL
    }

    final image = NetworkImage(imageUrl);
    final Completer<ImageSize> completer =
    Completer<ImageSize>(); // Specify generic type

    final ImageStream stream = image.resolve(ImageConfiguration.empty);
    stream.addListener(
      ImageStreamListener((ImageInfo info, bool synchronousCall) {
        completer.complete(ImageSize(
            info.image.width.toDouble(), info.image.height.toDouble()));
      }),
    );

    return completer.future;
  }
}

class ImageSize {
  final double width;
  final double height;

  ImageSize(this.width, this.height);
}