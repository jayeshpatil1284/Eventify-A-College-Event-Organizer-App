// import 'package:demo/desc_pages/past.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:eventify/config/routes.dart';
import 'package:eventify/pages/shared/login_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'BottomNavigation.dart';
import 'add.dart';
import 'completed_list.dart';
import 'event_description.dart';
import 'profile_page.dart';
import 'qr_scanner.dart'; // Import HomePage (Assuming you have a HomePage)

import 'package:shared_preferences/shared_preferences.dart'; // Add shared_preferences import

class ExplorePage extends StatefulWidget {
  // final String? username;

  const ExplorePage({super.key});

  @override
  _ExplorePageState createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  int _selectedIndex = 0; // Variable to keep track of the selected index
  String? _profilePicUrl; // Variable to hold the profile picture URL
  String? name;

  TextEditingController searchController = TextEditingController();
  FocusNode searchFocusNode = FocusNode();
  List<DocumentSnapshot> filteredCards = [];

  List<DocumentSnapshot> events = [];

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _fetchProfilePic(); // Call the method to fetch the profile picture URL
    searchController.addListener(filterSearchResults);
  }

  void filterSearchResults() {
    String query = searchController.text.toLowerCase();

    setState(() {
      if (query.isEmpty) {
        filteredCards = List.from(events);
        searchFocusNode.unfocus();
      } else {
        filteredCards = events
            .where((item) =>
                (item.data() as Map<String, dynamic>)['title'] != null &&
                (item.data() as Map<String, dynamic>)['title']
                    .toLowerCase()
                    .contains(query))
            .toList();
      }
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    searchFocusNode.dispose();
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
        _showProfileMissingDialog();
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

  void _showProfileMissingDialog() {
    showDialog(
      context: context,
      barrierDismissible:
          false, // Make the dialog non-dismissible (can't close by tapping outside)
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Profile Missing'),
          content: Text('Please complete your profile first.'),
          actions: [
            TextButton(
              onPressed: () {
                // Navigate to the profile page when the button is pressed
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => ProfilePage()),
                );
              },
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.blueAccent, // Button background color
              ),
              child: Text('Go to Profile'),
            ),
          ],
        );
      },
    );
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

  // Build the horizontal calendar UI
  Widget buildHorizontalCalendar() {
    int daysInMonth = DateTime(_focusedDay.year, _focusedDay.month + 1, 0).day;
    List<DateTime> daysOfMonth = List.generate(daysInMonth, (index) {
      return DateTime(_focusedDay.year, _focusedDay.month, index + 1);
    });

    final size = MediaQuery.of(context).size;

    // Increase day width to allow for more space (e.g., 0.15 for more room)
    double dayWidth =
        size.width * 0.15; // Increase the width to give more space
    double fontSizeDay =
        size.width * 0.04; // Adjust day font size based on screen width
    double fontSizeWeekDay =
        size.width * 0.03; // Adjust weekday font size based on screen width

    DateTime today = DateTime.now();

    // Ensure that the default selected day is today when the widget builds
    _selectedDay ??= today;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize
            .min, // Prevent overflow by using minimum space for the Row
        children: daysOfMonth.map((day) {
          bool isToday = isSameDay(today, day); // Check if the day is today
          bool isSelected =
              isSameDay(_selectedDay, day); // Check if the day is selected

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
                  color: (isSelected && !isToday)
                      ? Colors.black38
                      : Colors.transparent,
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
                      color: isToday
                          ? Colors.white
                          : (isSelected ? Color(0xFF3C2473) : Colors.black),
                    ),
                  ),
                  // Weekday abbreviation text
                  Text(
                    DateFormat('EEE').format(day),
                    style: TextStyle(
                      fontSize: fontSizeWeekDay,
                      fontWeight: FontWeight.w400,
                      color: isToday
                          ? Colors.white
                          : (isSelected ? Color(0xFF3C2473) : Colors.black),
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

  // Function to show profile options
  void _showProfileOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.person),
                title: const Text('View Profile'),
                onTap: () {
                  Navigator.pop(context); // Close the bottom sheet
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                        builder: (context) =>
                            ProfilePage()), // Navigate to ProfilePage
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Logout'),
                onTap: () {
                  Navigator.pop(context); // Close the bottom sheet
                  _logout(context); // Call the logout function
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // Logout function
  /*void _logout() {
    // Clear user data if necessary
    // For example: await UserPreferences.clear();

    // Navigate back to the home page and clear the navigation stack
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
          builder: (context) =>
              LoginPage()), // Replace with your actual home page
      (Route<dynamic> route) => false, // Remove all previous routes
    );
  }*/

  // Function to show scrollable year picker
  void _showYearPicker() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        int currentYear = _focusedDay.year;
        List<int> years = List.generate(86, (index) => 2015 + index);

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                'Select Year',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView.builder(
                itemCount: years.length,
                itemBuilder: (BuildContext context, int index) {
                  return ListTile(
                    title: Text(years[index].toString()),
                    onTap: () {
                      setState(() {
                        _focusedDay =
                            DateTime(years[index], _focusedDay.month, 1);
                      });
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  // Function to show scrollable month picker
  void _showMonthPicker() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        List<String> months = List.generate(
            12, (index) => DateFormat('MMMM').format(DateTime(0, index + 1)));

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                'Select Month',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView.builder(
                itemCount: months.length,
                itemBuilder: (BuildContext context, int index) {
                  return ListTile(
                    title: Text(months[index]),
                    onTap: () {
                      setState(() {
                        _focusedDay = DateTime(_focusedDay.year, index + 1, 1);
                      });
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  // Function to handle back navigation
  // Future<bool> _onWillPop() async {
  //   // Prevent back navigation from ExplorePage
  //   return false; // Return false to prevent back navigation
  // }

  Future<List<Map<String, dynamic>>> _fetchMatchingEvents(
      DateTime selectedDate) async {
    // Step 1: Fetch Student's Branch and Year
    // Map<String, String> studentData = await _fetchUserBranchAndYear();

    // if (studentData.isEmpty) {
    //   print("No student data found.");
    //   return []; // Return empty list if no student data found
    // }

    //String userBranch = studentData['Branch'] ?? '';
    //String userYear = studentData['Year'] ?? '';

    //print("Fetched Branch: $userBranch, Year: $userYear");

    try {
      // Step 2: Query the Events collection to match Branch first
      QuerySnapshot eventQuery = await _firestore
          .collection('Events')
          //.where('selected_branches', arrayContains: userBranch) // Match branch first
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
        eventData['eventId'] = eventDoc.id; // 🔹 Add Firestore Document ID

        // Check if the event matches the selected year
        // bool matchesYear = eventData['selected_years'] != null &&
        //     eventData['selected_years'].contains(userYear);

        // Check if the event matches the selected date
        bool matchesDate = false;
        if (eventData['date'] != null) {
          try {
            DateTime eventDate = DateTime.parse(
                eventData['date']); // Convert string date to DateTime
            matchesDate = isSameDay(eventDate, selectedDate);
          } catch (e) {
            print("Invalid date format in event: ${eventData['date']}");
          }
        }

        // Add event only if both Year and Date match
        if (matchesDate) {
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

  void _onItemTapped(int index) {
    if (index != 0) {
      switch (index) {
        case 0:
        // Already on My Certificates page
        case 1:
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              transitionDuration: Duration(milliseconds: 200),
              pageBuilder: (context, animation, secondaryAnimation) =>
                  AddEvent(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                const begin = Offset(1.0, 0.0); // Slide from left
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
    final size = MediaQuery.of(context).size;
    final user = FirebaseAuth.instance.currentUser;

    int _selectedIndex = 0; // 🔧 Added index for bottom navigation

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
      //onWillPop: _onWillPop, // Intercept back button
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
                            'Hi, $name 👋',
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
                              Live(),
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
                          Icons.qr_code_scanner,
                          color: Colors.black,
                          size: size.width * 0.06,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: size.height * 0.02),
              SizedBox(height: size.height * 0.03),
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
              ), //paste it instead of search bar
              // TextField(
              //   controller: searchController,
              //   focusNode: searchFocusNode,
              //   decoration: InputDecoration(
              //     filled: true,
              //     fillColor: Colors.grey[200],
              //     prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
              //     hintText: 'Search Events',
              //     border: OutlineInputBorder(
              //       borderRadius: BorderRadius.circular(30),
              //       borderSide: BorderSide.none,
              //     ),
              //   ),
              // ),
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

              SizedBox(
                height: size.height * 0.10,
                child: buildHorizontalCalendar(),
              ),
              SizedBox(height: size.height * 0.01),
              Expanded(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _fetchMatchingEvents(_selectedDay ?? DateTime.now()),
                  builder: (context, snapshot) {
                    // Check the status of the Future
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.black), // Set the color to black
                        ),
                      ); // Show loading indicator while fetching
                    }
                    if (snapshot.hasError) {
                      return Center(
                          child: Text(
                              'Error: ${snapshot.error}')); // Show error if fetching fails
                    }

                    // If there is no data or the data is empty, show 0 events count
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
                              fontSize:
                                  MediaQuery.of(context).size.width * 0.05,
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
                                    child: Center(
                                      child: Text(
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
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    padding: EdgeInsets.zero,
                                    itemBuilder: (context, index) {
                                      final event = eventsList[index];

                                      // extract event data (same as your original code)
                                      String eventTitle =
                                          event['title'] ?? 'Event Title';
                                      String eventDate =
                                          event['date'] ?? '2023-01-01';
                                      String eventLocation =
                                          event['location'] ?? 'Location';
                                      String eventOrganizer =
                                          event['organizedBy'] ?? 'Organizer';
                                      String registrationEndDate =
                                          event['registrationEndDate'] ?? 'N/A';
                                      String imageUrl = event['image'] ?? '';
                                      String time = event['time'] ?? 'N/A';
                                      String registrationEndTime =
                                          event['registrationEndTime'] ?? 'N/A';

                                      DateTime parsedEventDate =
                                          DateTime.parse(eventDate);
                                      String formattedEventDate =
                                          DateFormat('dd MMMM yyyy')
                                              .format(parsedEventDate);

                                      String formattedRegistrationEndDate =
                                          'N/A';
                                      if (registrationEndDate != 'N/A') {
                                        try {
                                          DateTime parsedRegistrationEndDate =
                                              DateTime.parse(
                                                  registrationEndDate);
                                          formattedRegistrationEndDate =
                                              DateFormat('dd MMMM yyyy').format(
                                                  parsedRegistrationEndDate);
                                        } catch (_) {
                                          formattedRegistrationEndDate =
                                              'Invalid date';
                                        }
                                      }

                                      return Container(
                                        width: double.infinity,
                                        margin:
                                            const EdgeInsets.only(bottom: 16),
                                        child: Card(
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(16)),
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
                                                  errorBuilder: (context, error,
                                                          stackTrace) =>
                                                      Container(
                                                    color: Colors.grey[300],
                                                    alignment: Alignment.center,
                                                    child: Icon(
                                                        Icons.broken_image,
                                                        size: 40,
                                                        color:
                                                            Colors.grey[700]),
                                                  ),
                                                ),
                                              ),
                                              Positioned(
                                                bottom: 10,
                                                left: 10,
                                                right: 10,
                                                child: Material(
                                                  elevation: 8,
                                                  borderRadius:
                                                      BorderRadius.circular(16),
                                                  color: Colors.white
                                                      .withOpacity(0.95),
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.all(5),
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .only(
                                                                  left: 8.0),
                                                          child: Text(
                                                            eventTitle,
                                                            style:
                                                                const TextStyle(
                                                              fontSize: 20,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              color: Colors
                                                                  .black87,
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            height: 2),
                                                        Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                                  horizontal:
                                                                      8.0),
                                                          child: Column(
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .start,
                                                            children: [
                                                              Row(
                                                                children: [
                                                                  Text(
                                                                    formattedEventDate,
                                                                    style:
                                                                        const TextStyle(
                                                                      color: Colors
                                                                          .black,
                                                                      fontSize:
                                                                          14,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .bold,
                                                                    ),
                                                                  ),
                                                                  const Spacer(),
                                                                  Row(
                                                                    mainAxisSize:
                                                                        MainAxisSize
                                                                            .min,
                                                                    children: [
                                                                      const Icon(
                                                                          Icons
                                                                              .location_on,
                                                                          size:
                                                                              16,
                                                                          color:
                                                                              Colors.black),
                                                                      const SizedBox(
                                                                          width:
                                                                              4),
                                                                      Padding(
                                                                        padding: const EdgeInsets
                                                                            .only(
                                                                            right:
                                                                                12.0),
                                                                        child:
                                                                            Text(
                                                                          eventLocation,
                                                                          style:
                                                                              const TextStyle(color: Colors.black),
                                                                          overflow:
                                                                              TextOverflow.ellipsis,
                                                                        ),
                                                                      ),
                                                                    ],
                                                                  ),
                                                                ],
                                                              ),
                                                              const SizedBox(
                                                                  height: 2),
                                                              Row(
                                                                children: [
                                                                  const Icon(
                                                                      Icons
                                                                          .access_time,
                                                                      size: 16,
                                                                      color: Colors
                                                                          .black),
                                                                  const SizedBox(
                                                                      width: 4),
                                                                  Text(
                                                                      '$time onwards',
                                                                      style: const TextStyle(
                                                                          color:
                                                                              Colors.black)),
                                                                ],
                                                              ),
                                                              const SizedBox(
                                                                  height: 2),
                                                              Row(
                                                                mainAxisAlignment:
                                                                    MainAxisAlignment
                                                                        .spaceBetween,
                                                                children: [
                                                                  Expanded(
                                                                    child:
                                                                        Column(
                                                                      crossAxisAlignment:
                                                                          CrossAxisAlignment
                                                                              .start,
                                                                      children: [
                                                                        const Text(
                                                                          'Registration ends on :',
                                                                          style:
                                                                              TextStyle(
                                                                            color:
                                                                                Colors.black,
                                                                            fontWeight:
                                                                                FontWeight.bold,
                                                                          ),
                                                                        ),
                                                                        const SizedBox(
                                                                            height:
                                                                                4),
                                                                        Text(
                                                                          '$formattedRegistrationEndDate @ $registrationEndTime',
                                                                          style:
                                                                              const TextStyle(color: Colors.black),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                  ElevatedButton(
                                                                    onPressed:
                                                                        () {
                                                                      Navigator
                                                                          .pushReplacement(
                                                                        context,
                                                                        MaterialPageRoute(
                                                                          builder: (context) =>
                                                                              EventDescriptionPage(eventId: event['eventId']),
                                                                        ),
                                                                      );
                                                                    },
                                                                    style: ElevatedButton
                                                                        .styleFrom(
                                                                      backgroundColor:
                                                                          Color(
                                                                              0xff004080),
                                                                      padding: const EdgeInsets
                                                                          .symmetric(
                                                                          horizontal:
                                                                              20,
                                                                          vertical:
                                                                              10),
                                                                      shape:
                                                                          RoundedRectangleBorder(
                                                                        borderRadius:
                                                                            BorderRadius.circular(12),
                                                                      ),
                                                                    ),
                                                                    child: const Text(
                                                                        'Details',
                                                                        style: TextStyle(
                                                                            fontSize:
                                                                                15,
                                                                            color:
                                                                                Colors.white)),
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
            ],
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



//         ),
//       ),
//     );
//   }
// }





















































// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';

// class FacultyDashboard extends StatelessWidget {
//   const FacultyDashboard({Key? key}) : super(key: key);

//   @override
//   Widget build(BuildContext context) {
//     final User? user = FirebaseAuth.instance.currentUser;
//     final String? userName = user?.email;

//     return Scaffold(
//       appBar: AppBar(
//         title: const Text("Faculty Dashboard"),
//         backgroundColor: const Color(0xff3482ff),
//         leading: IconButton(
//           icon: const Icon(Icons.logout),
//           onPressed: () async {
//             await FirebaseAuth.instance.signOut(); // Sign out from Firebase
//             Navigator.pushReplacementNamed(context, '/login'); // Redirect to the login page
//           },
//         ),
//       ),
//       body: Padding(
//         padding: const EdgeInsets.all(16.0),
//         child: Column(
//           children: [
//             // Welcome Message
//             Text(
//               'Welcome, $userName!',
//               style: const TextStyle(
//                 fontSize: 24,
//                 fontWeight: FontWeight.bold,
//                 color: Color(0xff3482ff),
//               ),
//             ),
//             const SizedBox(height: 20),

//             // Faculty Dashboard Content (Sample items)
//             Card(
//               elevation: 5,
//               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
//               child: ListTile(
//                 title: const Text('View Courses'),
//                 subtitle: const Text('Manage and view your courses'),
//                 leading: const Icon(Icons.book),
//                 onTap: () {
//                   // Navigate to course management page
//                 },
//               ),
//             ),
//             const SizedBox(height: 10),
//             Card(
//               elevation: 5,
//               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
//               child: ListTile(
//                 title: const Text('View facultys'),
//                 subtitle: const Text('Check faculty details and grades'),
//                 leading: const Icon(Icons.person),
//                 onTap: () {
//                   // Navigate to faculty management page
//                 },
//               ),
//             ),
//             const SizedBox(height: 10),
//             Card(
//               elevation: 5,
//               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
//               child: ListTile(
//                 title: const Text('Notifications'),
//                 subtitle: const Text('Check your faculty notifications'),
//                 leading: const Icon(Icons.notifications),
//                 onTap: () {
//                   // Navigate to notification page
//                 },
//               ),
//             ),
//             const SizedBox(height: 20),

//             // Logout Button
//             ElevatedButton(
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: const Color(0xff3482ff),  // Correct parameter for button background color
//                 fixedSize: Size(double.infinity, 50),
//                 elevation: 5,
//               ),
//               onPressed: () async {
//                 await FirebaseAuth.instance.signOut();
//                 Navigator.pushReplacementNamed(context, '/login'); // Navigate back to login page
//               },
//               child: const Text(
//                 'Log Out',
//                 style: TextStyle(fontSize: 20, color: Colors.white),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }


