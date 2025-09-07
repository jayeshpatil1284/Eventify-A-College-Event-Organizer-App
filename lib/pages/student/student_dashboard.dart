import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Import Firestore package
import 'package:intl/intl.dart';
import 'AboutAppPage.dart';
import 'event_description.dart';
import 'student_profile_page.dart'; // Import ProfilePage
import 'student_login.dart';
import 'my_certificates_page.dart'; // Import MyCertificatesPage
import 'my_events_page.dart'; // Import MyEventsPage
import 'notifications_page.dart'; // Import NotificationsPage
import 'package:table_calendar/table_calendar.dart';
import 'package:flutter/services.dart'; // Import to use SystemNavigator.pop()
import 'package:shared_preferences/shared_preferences.dart'; // Add shared_preferences import
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';


class StudentDashboard extends StatefulWidget {
  const StudentDashboard({Key? key}) : super(key: key);

  @override
  _StudentDashboardState createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  int _selectedIndex = 0;
  String? _profilePicUrl; // Variable to hold the profile picture URL
  // Variables to store user's branch and year
  String userBranch = "";
  String userYear = "";
  String _firstName = '';  // This should be a class-level variable


  // List to store the events that match the branch and year
  List<DocumentSnapshot> events = [];

  FirebaseAuth _auth = FirebaseAuth.instance;
  FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();

    // Fetch the profile picture
    _fetchProfilePic();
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

      // Query the 'students' collection to find the document with matching Email
      QuerySnapshot studentQuery = await FirebaseFirestore.instance
          .collection('students')
          .where('Email', isEqualTo: userEmail)
          .limit(1)
          .get();

      if (studentQuery.docs.isEmpty) {
        print("No student document found for email: $userEmail");
        return;
      }

      DocumentSnapshot studentSnapshot = studentQuery.docs.first;
      String studentDocId = studentSnapshot.id; // Get the student document ID
      print("Student document found with ID: $studentDocId");

      // Now, check if the Profile sub-collection exists dynamically using the studentDocId
      QuerySnapshot profileQuery = await FirebaseFirestore.instance
          .collection('students')
          .doc(studentDocId)
          .collection('Profile')
          .limit(1)
          .get();

      if (profileQuery.docs.isEmpty) {
        // Show a dialog if the profile does not exist
        _showProfileMissingDialog();
        return;
      }

      DocumentSnapshot profileDoc = profileQuery.docs.first;
      var profileData = profileDoc.data() as Map<String, dynamic>;

      setState(() {
        // Now set the profile picture URL
        _profilePicUrl = profileData['ProfilePicURL']; // Fetch the profile picture URL
        // Fetch the Name and extract the first word
        String userName = profileData['Name'] ?? '';
        _firstName = userName.isNotEmpty ? userName.split(' ').first : 'Student';  // Fallback to 'Student' if name is empty  // Get the first word of the Name
      });

      print("Profile picture URL and first name fetched successfully!");

    } catch (e) {
      print("Error fetching profile picture: $e");
    }
  }
  // Method to show the dialog when the profile does not exist
  void _showProfileMissingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false, // User must tap button to dismiss
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          backgroundColor: Theme.of(context).colorScheme.surface,
          title: Text(
            'Profile Missing',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 22,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          content: Text(
            'Please complete your profile first.',
            style: TextStyle(
              fontSize: 16,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => StudentProfilePage()),
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white, // Text/icon color
              ),
              child: Text('Go to Profile'),
            ),
          ],
        );
      },
    );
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
  Future<void> _handleRefresh() async {
    setState(() {});
  }
  String getGreeting() {
    DateTime now = DateTime.now().toUtc().add(Duration(hours: 5, minutes: 30));
    int hour = now.hour;

    if (hour >= 5 && hour < 12) {
      return 'Good Morning☀️!';
    } else if (hour >= 12 && hour < 17) {
      return 'Good Afternoon!';
    } else {
      return 'Good Evening!';
    }
  }


  Widget buildHorizontalCalendar() {
    int daysInMonth = DateTime(_focusedDay.year, _focusedDay.month + 1, 0).day;
    List<DateTime> daysOfMonth = List.generate(daysInMonth, (index) {
      return DateTime(_focusedDay.year, _focusedDay.month, index + 1);
    });

    final size = MediaQuery.of(context).size;

    // Increase day width to allow for more space (e.g., 0.15 for more room)
    double dayWidth = size.width * 0.15; // Increase the width to give more space
    double fontSizeDay = size.width * 0.04; // Adjust day font size based on screen width
    double fontSizeWeekDay = size.width * 0.03; // Adjust weekday font size based on screen width

    DateTime today = DateTime.now();

    // Ensure that the default selected day is today when the widget builds
    _selectedDay ??= today;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min, // Prevent overflow by using minimum space for the Row
        children: daysOfMonth.map((day) {
          bool isToday = isSameDay(today, day); // Check if the day is today
          bool isSelected = isSameDay(_selectedDay, day); // Check if the day is selected

          // Adjust width slightly for Monday and Wednesday (if needed, but now we increase width for all)
          double adjustedDayWidth = dayWidth;

          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedDay = day;
              });
            },
            child: Container(
              width: adjustedDayWidth, // Increased width for each day container
              margin: EdgeInsets.symmetric(horizontal: 8),
              padding: EdgeInsets.symmetric(vertical: 10, horizontal: 10),
              decoration: BoxDecoration(
                color: isToday ? Color(0xff5a7ccf) : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: (isSelected && !isToday) ? Colors.black38 : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Day number text
                  Text(
                    DateFormat('d').format(day),
                    style: TextStyle(
                      fontSize: fontSizeDay,
                      fontWeight: FontWeight.bold,
                      color: isToday ? Colors.white : (isSelected ? Color(0xFF3C2473) : Colors.black),
                    ),
                  ),
                  // Weekday abbreviation text
                  Text(
                    DateFormat('EEE').format(day),
                    style: TextStyle(
                      fontSize: fontSizeWeekDay,
                      fontWeight: FontWeight.w400,
                      color: isToday ? Colors.white : (isSelected ? Color(0xFF3C2473) : Colors.black),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }


  void _showProfileOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white, // white background
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.person, color: Colors.black),
                title: const Text('View Profile', style: TextStyle(color: Colors.black)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => StudentProfilePage()),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.black),
                title: const Text('Logout', style: TextStyle(color: Colors.black)),
                onTap: () {
                  Navigator.pop(context);
                  _logout();
                },
              ),
              ListTile(
                leading: const Icon(Icons.info_outline, color: Colors.black),
                title: const Text('About App & Team', style: TextStyle(color: Colors.black)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => AboutAppPage()),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }


  Future<Map<String, String>> _fetchUserBranchAndYear() async {
    User? user = _auth.currentUser;
    if (user == null) {
      print("User not logged in");
      return {}; // Return empty map if the user is not logged in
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
        return {}; // Return empty map if no student document is found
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

      // If Profile document is not found, return empty map
      if (profileQuery.docs.isEmpty) {
        print("Profile document not found for student ID: $studentDocId");
        return {};
      }

      DocumentSnapshot profileDoc = profileQuery.docs.first;
      var profileData = profileDoc.data() as Map<String, dynamic>;

      // Extract Branch and Year from Profile data
      String userBranch = profileData['Branch'] ?? '';
      String userYear = profileData['Year'] ?? '';

      print("Branch: $userBranch, Year: $userYear fetched successfully!");

      // Return the data as a map (you can use this data where required)
      return {
        'Branch': userBranch,
        'Year': userYear,
      };

    } catch (e) {
      print("Error fetching student data: $e");
      return {}; // Return empty map in case of an error
    }
  }

  Future<List<Map<String, dynamic>>> _fetchMatchingEvents(DateTime selectedDate) async {
    // Step 1: Fetch Student's Branch and Year
    Map<String, String> studentData = await _fetchUserBranchAndYear();

    if (studentData.isEmpty) {
      print("No student data found.");
      return []; // Return empty list if no student data found
    }

    String userBranch = studentData['Branch'] ?? '';
    String userYear = studentData['Year'] ?? '';

    print("Fetched Branch: $userBranch, Year: $userYear");

    try {
      // Step 2: Query the Events collection to match Branch first
      QuerySnapshot eventQuery = await _firestore
          .collection('Events')
          .where('selected_branches', arrayContains: userBranch) // Match branch first
          .get();

      if (eventQuery.docs.isEmpty) {
        print("No events found for the selected branch.");
        return []; // Return empty list if no events for the selected branch
      }

      // Step 3: Filter events by matching Year and Selected Date
      List<Map<String, dynamic>> filteredEventsList = [];

      for (var eventDoc in eventQuery.docs) {
        var eventData = eventDoc.data() as Map<String, dynamic>;

        // Include the document ID in the event data
        eventData['eventId'] = eventDoc.id;  // 🔹 Add Firestore Document ID

        // Check if the event matches the selected year
        bool matchesYear = eventData['selected_years'] != null &&
            eventData['selected_years'].contains(userYear);

        // Check if the event matches the selected date
        bool matchesDate = false;
        if (eventData['date'] != null) {
          try {
            DateTime eventDate = DateTime.parse(eventData['date']); // Convert string date to DateTime
            matchesDate = isSameDay(eventDate, selectedDate);
          } catch (e) {
            print("Invalid date format in event: ${eventData['date']}");
          }
        }

        // Add event only if both Year and Date match
        if (matchesYear && matchesDate) {
          filteredEventsList.add(eventData);
        }
      }

      if (filteredEventsList.isEmpty) {
        print("No events found for the selected branch, year, and date.");
        return []; // Return empty list if no events match all conditions
      }

      print("Found ${filteredEventsList.length} matching events.");
      return filteredEventsList; // Return the list of filtered events

    } catch (e) {
      print("Error fetching matching events: $e");
      return []; // Return empty list in case of an error
    }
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
        backgroundColor: Colors.white,
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: size.height * 0.05),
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
                            'Hi, $_firstName 👋',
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
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        PageRouteBuilder(
                          pageBuilder: (context, animation, secondaryAnimation) =>
                              NotificationsPage(),
                          transitionsBuilder: (context, animation, secondaryAnimation, child) {
                            final offsetAnimation = Tween<Offset>(
                              begin: const Offset(0.0, -1.0), // Top-right corner
                              end: Offset.zero,
                            ).animate(CurvedAnimation(
                              parent: animation,
                              curve: Curves.easeOut,
                            ));

                            return SlideTransition(
                              position: offsetAnimation,
                              child: child,
                            );
                          },
                          transitionDuration: const Duration(milliseconds: 300),
                        ),
                      );
                    },
                    child: Material(
                      elevation: 4.0, // adjust the shadow strength
                      shape: const CircleBorder(), // make it circular
                      shadowColor: Colors.black38, // optional: controls shadow color
                      child: CircleAvatar(
                        radius: size.width * 0.055,
                        backgroundColor: Colors.grey[300],
                        child: Icon(
                          Icons.notifications,
                          color: Colors.black,
                          size: size.width * 0.06,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: size.height * 0.02),
              // Month-based PNG Banner
              Center(
                child: Material(
                  elevation: 4, // Increase for stronger shadow
                  borderRadius: BorderRadius.circular(20.0),
                  shadowColor: Colors.black54, // Customize if needed
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20.0),
                    child: Image.asset(
                      'assets/images/${DateFormat('MMMM').format(DateTime.now()).toLowerCase()}.png',
                      width: double.infinity,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              SizedBox(height: size.height * 0.03),
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        builder: (BuildContext context) {
                          return Container(
                            height: 400,
                            child: Column(
                              children: [
                                // Header for Month Selection with dark blue background
                                Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Center(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF000000), // dark blue
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'Select Month',
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white, // white text for contrast
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: ListView.builder(
                                    itemCount: 12,
                                    itemBuilder: (context, index) {
                                      return ListTile(
                                        title: Center(
                                          child: Text(
                                            DateFormat('MMMM').format(DateTime(0, index + 1)),
                                            style: TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w500,
                                              color: Colors.black,
                                            ),
                                          ),
                                        ),
                                        onTap: () {
                                          setState(() {
                                            _focusedDay = DateTime(_focusedDay.year, index + 1, _focusedDay.day);
                                          });
                                          Navigator.pop(context);
                                        },
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                    child: Text(
                      DateFormat('MMMM').format(_focusedDay),
                      style: TextStyle(
                        fontSize: size.width * 0.05,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        builder: (BuildContext context) {
                          return Container(
                            height: 500,
                            child: Column(
                              children: [
                                // Header for Year Selection with dark blue background
                                Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Center(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF000000), // dark blue
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'Select Year',
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white, // white text for contrast
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: ListView.builder(
                                    itemCount: 2100 - 2025 + 1,
                                    itemBuilder: (context, index) {
                                      int year = 2016 + index;
                                      return ListTile(
                                        title: Center(
                                          child: Text(
                                            year.toString(),
                                            style: TextStyle(
                                              fontSize: 20,
                                              color: Colors.black,
                                            ),
                                          ),
                                        ),
                                        onTap: () {
                                          setState(() {
                                            _focusedDay = DateTime(year, _focusedDay.month, _focusedDay.day);
                                          });
                                          Navigator.pop(context);
                                        },
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                    child: Text(
                      DateFormat(' yyyy').format(_focusedDay),
                      style: TextStyle(
                        fontSize: size.width * 0.05,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: size.height * 0.01),
              Container(
                height: size.height * 0.10,
                child: buildHorizontalCalendar(),
              ),
              SizedBox(height: size.height * 0.01),

              // Add content like event cards or lists below
              Expanded(
                child: Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: Theme.of(context).colorScheme.copyWith(
                      primary: Colors.black, // Set refresh indicator color here
                    ),
                  ),
                child: RefreshIndicator(
                  onRefresh: _handleRefresh,
                  child: FutureBuilder<List<Map<String, dynamic>>>(
                    future: _fetchMatchingEvents(_selectedDay ?? DateTime.now()),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: 6,
                          itemBuilder: (context, index) {
                            return const ShimmerNotificationItem();
                          },
                        );
                      }

                      if (snapshot.hasError) {
                        return Center(child: Text('Error: ${snapshot.error}'));
                      }

                      List<Map<String, dynamic>> eventsList = snapshot.data ?? [];

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // This part will remain fixed (not scrollable)
                          Padding(
                            padding: const EdgeInsets.only(left: 2.0, top: 10),
                            child: Text(
                              'Events (${eventsList.length})',
                              style: TextStyle(
                                fontSize: MediaQuery.of(context).size.width * 0.05,
                                fontWeight: FontWeight.w600,
                                color: Colors.black,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),

                          // This part will scroll
                          Expanded(
                            child: SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              child: Column(
                                children: [
                                  if (eventsList.isEmpty)
                                    const Padding(
                                      padding: EdgeInsets.only(top: 100.0),
                                      child: Center(child: Text(
                                          "No events found",
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.black,
                                        ),
                                      ),
                                    ),
                                    )
                                  else
                                    ListView.builder(
                                      itemCount: eventsList.length,
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      padding: EdgeInsets.zero,
                                      itemBuilder: (context, index) {
                                        final event = eventsList[index];

                                        // extract event data (same as your original code)
                                        String eventTitle = event['title'] ?? 'Event Title';
                                        String eventDate = event['date'] ?? '2023-01-01';
                                        String eventLocation = event['location'] ?? 'Location';
                                        String eventOrganizer = event['organizedBy'] ?? 'Organizer';
                                        String registrationEndDate = event['registrationEndDate'] ?? 'N/A';
                                        String imageUrl = event['image'] ?? '';
                                        String time = event['time'] ?? 'N/A';
                                        String registrationEndTime = event['registrationEndTime'] ?? 'N/A';

                                        DateTime parsedEventDate = DateTime.parse(eventDate);
                                        String formattedEventDate = DateFormat('dd MMMM yyyy').format(parsedEventDate);

                                        String formattedRegistrationEndDate = 'N/A';
                                        if (registrationEndDate != 'N/A') {
                                          try {
                                            DateTime parsedRegistrationEndDate = DateTime.parse(registrationEndDate);
                                            formattedRegistrationEndDate = DateFormat('dd MMMM yyyy').format(parsedRegistrationEndDate);
                                          } catch (_) {
                                            formattedRegistrationEndDate = 'Invalid date';
                                          }
                                        }

                                        return Container(
                                          width: double.infinity,
                                          margin: const EdgeInsets.only(bottom: 16),
                                          child: Card(
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                            elevation: 3,
                                            margin: EdgeInsets.zero,
                                            clipBehavior: Clip.antiAlias,
                                            child: Stack(
                                              children: [
                                                SizedBox(
                                                  height: 250,
                                                  width: double.infinity,
                                                  child: Image.network(
                                                    imageUrl,
                                                    fit: BoxFit.cover,
                                                    errorBuilder: (context, error, stackTrace) => Container(
                                                      color: Colors.grey[300],
                                                      alignment: Alignment.center,
                                                      child: Icon(Icons.broken_image, size: 40, color: Colors.grey[700]),
                                                    ),
                                                  ),
                                                ),
                                                Positioned(
                                                  bottom: 10,
                                                  left: 10,
                                                  right: 10,
                                                  child: Material(
                                                    elevation: 8,
                                                    borderRadius: BorderRadius.circular(16),
                                                    color: Colors.white.withOpacity(0.95),
                                                    child: Container(
                                                      padding: const EdgeInsets.all(5),
                                                      child: Column(
                                                        crossAxisAlignment: CrossAxisAlignment.start,
                                                        children: [
                                                          Padding(
                                                            padding: const EdgeInsets.only(left: 8.0),
                                                            child: Text(
                                                              eventTitle,
                                                              style: const TextStyle(
                                                                fontSize: 20,
                                                                fontWeight: FontWeight.bold,
                                                                color: Colors.black87,
                                                              ),
                                                            ),
                                                          ),
                                                          const SizedBox(height: 2),
                                                          Padding(
                                                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                                                            child: Column(
                                                              crossAxisAlignment: CrossAxisAlignment.start,
                                                              children: [
                                                                Row(
                                                                  children: [
                                                                    Text(
                                                                      formattedEventDate,
                                                                      style: const TextStyle(
                                                                        color: Colors.black,
                                                                        fontSize: 14,
                                                                        fontWeight: FontWeight.bold,
                                                                      ),
                                                                    ),
                                                                    const Spacer(),
                                                                    Row(
                                                                      mainAxisSize: MainAxisSize.min,
                                                                      children: [
                                                                        const Icon(Icons.location_on, size: 16, color: Colors.black),
                                                                        const SizedBox(width: 4),
                                                                        Padding(
                                                                          padding: const EdgeInsets.only(right: 12.0),
                                                                          child: Text(
                                                                            eventLocation,
                                                                            style: const TextStyle(color: Colors.black),
                                                                            overflow: TextOverflow.ellipsis,
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ],
                                                                ),
                                                                const SizedBox(height: 2),
                                                                Row(
                                                                  children: [
                                                                    const Icon(Icons.access_time, size: 16, color: Colors.black),
                                                                    const SizedBox(width: 4),
                                                                    Text('$time onwards', style: const TextStyle(color: Colors.black)),
                                                                  ],
                                                                ),
                                                                const SizedBox(height: 2),
                                                                Row(
                                                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                                  children: [
                                                                    Expanded(
                                                                      child: Column(
                                                                        crossAxisAlignment: CrossAxisAlignment.start,
                                                                        children: [
                                                                          const Text(
                                                                            'Registration ends on :',
                                                                            style: TextStyle(
                                                                              color: Colors.black,
                                                                              fontWeight: FontWeight.bold,
                                                                            ),
                                                                          ),
                                                                          const SizedBox(height: 4),
                                                                          Text(
                                                                            '$formattedRegistrationEndDate @ $registrationEndTime',
                                                                            style: const TextStyle(color: Colors.black),
                                                                          ),
                                                                        ],
                                                                      ),
                                                                    ),
                                                                    ElevatedButton(
                                                                      onPressed: () {
                                                                        Navigator.pushReplacement(
                                                                          context,
                                                                          MaterialPageRoute(
                                                                            builder: (context) => EventDescriptionPage(eventId: event['eventId'], time: event['time']),
                                                                          ),
                                                                        );
                                                                      },
                                                                      style: ElevatedButton.styleFrom(
                                                                        backgroundColor: Color(0xFF004080),
                                                                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                                                        shape: RoundedRectangleBorder(
                                                                          borderRadius: BorderRadius.circular(12),
                                                                        ),
                                                                      ),
                                                                      child: const Text('Attend', style: TextStyle(fontSize: 15, color: Colors.white)),
                                                                    ),
                                                                  ],
                                                                ),
                                                              ],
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
                                      },
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );

                    },
                  ),
                ),
              ),
              ),
            ],
          ),
        ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _selectedIndex,
      onDestinationSelected: (int index) {
        setState(() {
          _selectedIndex = index;
        });

        switch (index) {
          case 1:
            Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                transitionDuration: Duration(milliseconds: 200),
                pageBuilder: (context, animation, secondaryAnimation) => MyCertificatesPage(),
                transitionsBuilder: (context, animation, secondaryAnimation, child) {
                  const begin = Offset(1.0, 0.0); // Slide from right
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
                  const begin = Offset(1.0, 0.0); // Slide from right
                  const end = Offset.zero;
                  const curve = Curves.easeInOut;

                  final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
                  return SlideTransition(position: animation.drive(tween), child: child);
                },
              ),
            );
            break;
          case 3:
            Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                transitionDuration: Duration(milliseconds: 200),
                pageBuilder: (context, animation, secondaryAnimation) => StudentProfilePage(),
                transitionsBuilder: (context, animation, secondaryAnimation, child) {
                  const begin = Offset(1.0, 0.0); // Slide from right
                  const end = Offset.zero;
                  const curve = Curves.easeInOut;

                  final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
                  return SlideTransition(position: animation.drive(tween), child: child);
                },
              ),
            );
            break;
        }
      },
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

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 3,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // Shimmering image placeholder
            SizedBox(
              height: 250,
              width: double.infinity,
              child: Shimmer.fromColors(
                baseColor: Colors.grey.shade300,
                highlightColor: Colors.grey.shade100,
                child: Container(
                  color: Colors.white,
                ),
              ),
            ),
            // Shimmering text content placeholder
            Positioned(
              bottom: 10,
              left: 10,
              right: 10,
              child: Material(
                elevation: 8,
                borderRadius: BorderRadius.circular(16),
                color: Colors.white.withOpacity(0.95),
                child: Container(
                  padding: const EdgeInsets.all(5),
                  child: Shimmer.fromColors(
                    baseColor: Colors.grey.shade300,
                    highlightColor: Colors.grey.shade100,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title placeholder
                        Padding(
                          padding: const EdgeInsets.only(left: 8.0),
                          child: Container(
                            height: 25,
                            width: 150,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Date and location row placeholder
                              Row(
                                children: [
                                  Container(height: 12, width: 100, color: Colors.white),
                                  const Spacer(),
                                  Container(height: 12, width: 80, color: Colors.white),
                                ],
                              ),
                              const SizedBox(height: 10),
                              // Time row placeholder
                              Container(height: 12, width: 120, color: Colors.white),
                              const SizedBox(height: 10),
                              // Registration ends on text
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Left side: Column with Container1 and Container2
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(height: 12, width: 160, color: Colors.white),
                                      const SizedBox(height: 10),
                                      Container(height: 12, width: 180, color: Colors.white),
                                    ],
                                  ),
                                  const Spacer(),
                                  // Right side: Button placeholder taking full vertical height (12 + 10 + 12 = 28)
                                  Container(
                                    height: 34, // total height of both lines + spacing
                                    width: 90,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ],
                              ),

                            ],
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
    );

  }
}
