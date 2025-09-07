import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:eventify/pages/faculty/profile_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'student_dashboard.dart';
import 'student_profile_page.dart';
import 'my_events_page.dart';
import 'notifications_page.dart';
import 'certificate_detail_page.dart';
import 'package:shimmer/shimmer.dart';


class Event {
  final String name;
  final DateTime date; // Event date
  final bool isRegistered; // Indicates if the user registered for the event
  final String eventId; // Unique event ID (for querying Firestore)
  final String eventImage; // Event image URL
  final String eventLocation; // Event location
  final String eventOrganizer; // Event organizer
  final String eventDescription; // Event description
  final String registrationEndDate; // Registration end date
  final String registrationEndTime; // Registration end time
  final String studentName;
  final String eventFaculty;
  final String studentZPRN;

  Event({
    required this.name,
    required this.date,
    required this.isRegistered,
    required this.eventId,
    required this.eventImage,
    required this.eventLocation,
    required this.eventOrganizer,
    required this.eventDescription,
    required this.registrationEndDate,
    required this.registrationEndTime,
    required this.studentName,
    required this.eventFaculty,
    required this.studentZPRN,
  });
}

class MyCertificatesPage extends StatefulWidget {
  @override
  _MyCertificatesPageState createState() => _MyCertificatesPageState();
}

class _MyCertificatesPageState extends State<MyCertificatesPage> {
  int _selectedIndex = 1;
  List<Event> events = [];
  bool isLoading = true; // This will track the loading state

  @override
  void initState() {
    super.initState();
    _checkProfileExistence(); // Call the method to check profile existence
    _fetchUserRegisteredEvents();

  }

  // Method to check profile existence
  Future<void> _checkProfileExistence() async {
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
        // If the profile does not exist, update the flag and show the dialog
        _showProfileMissingDialog(); // Show dialog to guide user to the profile page
        return;
      }

      print("Profile exists!");
    } catch (e) {
      print("Error checking profile existence: $e");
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


  Future<void> _fetchUserRegisteredEvents() async {
    setState(() {
      isLoading = true; // Set loading state to true when fetching data
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        print('User is not logged in');
        return;
      }

      String userEmail = user.email ?? "";
      print("\n🔍 Fetching data for user: $userEmail");

      // Query the 'students' collection to find the document with matching Email
      QuerySnapshot studentQuery = await FirebaseFirestore.instance
          .collection('students')
          .where('Email', isEqualTo: userEmail)
          .limit(1)
          .get();

      if (studentQuery.docs.isEmpty) {
        print("[❌] No student document found for email: $userEmail");
        return;
      }

      DocumentSnapshot studentSnapshot = studentQuery.docs.first;
      String studentDocId = studentSnapshot.id;
      String zprn = studentSnapshot['ZPRN']; // Fetch ZPRN
      print("✅ Student found: Document ID = $studentDocId, ZPRN = $zprn");

      // Query the Event Registration collection for all events
      QuerySnapshot eventsQuery = await FirebaseFirestore.instance
          .collection('Event Registration') // Collection where events are stored
          .get();
      print('\n📌 Total Events in "Event Registration": ${eventsQuery.docs.length}');

      List<Event> userRegisteredEvents = [];

      // Loop through each event in the Event Registration collection
      for (var eventDoc in eventsQuery.docs) {
        String eventId = eventDoc.id;
        // Check if the student is registered for this event by looking in the 'Student Registration' sub-collection
        DocumentReference studentRegDoc = FirebaseFirestore.instance
            .collection('Event Registration')
            .doc(eventDoc.id) // Specific event document
            .collection('Student Registration') // The 'Student Registration' sub-collection
            .doc(zprn); // Check for a document with the ZPRN as the document ID

        DocumentSnapshot studentRegSnapshot = await studentRegDoc.get();

        if (!studentRegSnapshot.exists) {
          print('[⚠️] Student ($zprn) is NOT registered for event: $eventId');
          continue;
        }

        if (studentRegSnapshot['attendance'] != "Present") {
          print('[⚠️] Student registered for event: $eventId, but attendance is NOT marked as "Present".');
          continue;
        }

        print('✅ Student attended event: $eventId');

        // Step 4: Fetch Event Details from "Events" Collection
        DocumentSnapshot eventDetailsSnapshot = await FirebaseFirestore.instance
            .collection('Events')
            .doc(eventId)
            .get();

        if (!eventDetailsSnapshot.exists) {
          print('[❌] Event details not found for event ID: $eventId');
          continue;
        }

        // Extract event details
        String eventTitle = eventDetailsSnapshot['title'] ?? 'No Title';
        String eventImage = eventDetailsSnapshot['image'] ?? 'images/default.png';
        String eventLocation = eventDetailsSnapshot['location'] ?? 'Location TBD';
        String eventOrganizer = eventDetailsSnapshot['organizedBy'] ?? 'Unknown Organizer';
        String eventDescription = eventDetailsSnapshot['description'] ?? 'No description available.';
        String registrationEndDate = eventDetailsSnapshot['registrationEndDate'] ?? 'Not specified';
        String registrationEndTime = eventDetailsSnapshot['registrationEndTime'] ?? 'Not specified';
        String eventFaculty = eventDetailsSnapshot['name']??'Unknown Faculty';

        // Convert date and time
        String eventDateString = eventDetailsSnapshot['date'];
        DateTime eventDate = DateFormat('yyyy-MM-dd').parse(eventDateString);
        String eventTimeString = eventDetailsSnapshot['time'];
        DateTime eventTime = DateFormat('hh:mm a').parse(eventTimeString);
        DateTime eventDateTime = DateTime(eventDate.year, eventDate.month, eventDate.day, eventTime.hour, eventTime.minute);

        // Fetch student's name from registration document
        String studentName = studentRegSnapshot['Name'] ?? 'Unknown';
        String studentZPRN = studentRegSnapshot['ZPRN'] ?? "Unknown"; // Fetching 'ZPRN' field here

        // Check if the event has passed (i.e., if it's more than 24 hours ago)
        if (eventDateTime.toLocal().isBefore(DateTime.now().subtract(Duration(days: 1)).add(Duration(days: 1)))) {
          // Add to list
          userRegisteredEvents.add(Event(
            name: eventTitle,
            date: eventDateTime,
            isRegistered: true,
            eventId: eventId,
            eventImage: eventImage,
            eventLocation: eventLocation,
            eventOrganizer: eventOrganizer,
            eventDescription: eventDescription,
            registrationEndDate: registrationEndDate,
            registrationEndTime: registrationEndTime,
            studentName: studentName,
            eventFaculty: eventFaculty,
            studentZPRN: studentZPRN,
          ));

          print('🎟️ Event Added: $eventTitle on ${DateFormat('dd-MM-yyyy hh:mm a').format(eventDateTime)}');
        } else {
          print('[⚠️] Event ($eventId) is not yet available (less than 24 hours away).');
        }
      }

      // Filter to only show upcoming events, using date only comparison
      setState(() {
        events = userRegisteredEvents; // Include all registered events, both past and upcoming
        isLoading = false;
        print("Total events fetched: ${events.length}");
      });

      print("User's registered events fetched successfully.");
    } catch (e) {
      print("Error fetching registered events: $e");
      setState(() {
        isLoading = false; // Set loading state to false in case of error
      });
    }
  }

  void _onItemTapped(int index) {
    if (index != 1) {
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
        // Already on My Certificates page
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
    }
  }
  final List<Gradient> cardGradients = [
    // Gradient from your theme color to a lighter blue
    LinearGradient(
      colors: [
        Color(0xff5a7ccf),       // base color
        Color(0xff8a9eef),       // lighter, more pastel blue
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),

    // Slightly deeper shade to base color for elegant depth
    LinearGradient(
      colors: [
        Color(0xff4663b8),       // darker blue variant
        Color(0xff5a7ccf),       // base color
      ],
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
    ),

    // Blue to soft purple tint gradient (matching the purple hint)
    LinearGradient(
      colors: [
        Color(0xff5a7ccf),       // base color
        Color(0xff7a68d9),       // soft purple
      ],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ),

    // Soft gradient from pastel blue to near white (for a clean, fresh feel)
    LinearGradient(
      colors: [
        Color(0xffa1b8ff),       // pastel light blue
        Color(0xffdbe4ff),       // very light blue (almost white)
      ],
      begin: Alignment.bottomLeft,
      end: Alignment.topRight,
    ),
  ];


  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final preferredHeight = screenSize.height * 0.001;

    return WillPopScope(
      onWillPop: () async {
        _onItemTapped(0); // Redirect to Home
        return false;
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: Text('My Certificates'),
          titleSpacing: 0,
          automaticallyImplyLeading: false, // This removes the back arrow
          centerTitle: true,
          backgroundColor: Color(0xff5a7ccf),
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(preferredHeight),
            child: Container(),
          ),
        ),
        body: Builder(
          builder: (context) {
            if (isLoading) {
              return Column(
                children: [
                  const SizedBox(height: 20), // gap between app bar and shimmer
                  Expanded(
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: 5,
                      itemBuilder: (context, index) => const ShimmerNotificationItem(),
                    ),
                  ),
                ],
              );
            } else {
              if (events.isEmpty) {
                // Wrap with RefreshIndicator even if empty to allow refresh
                return RefreshIndicator(
                  onRefresh: _fetchUserRegisteredEvents,
                  color: Colors.black,                 // Spinner color
                  backgroundColor: Colors.white,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.7,
                        child: const Center(
                          child: Text(
                            "No certificates obtained yet.",
                            style: TextStyle(fontSize: 20, color: Colors.black),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              } else {
                return RefreshIndicator(
                  onRefresh: _fetchUserRegisteredEvents,
                  color: Colors.black,                 // Spinner color
                  backgroundColor: Colors.white, // Background behind the spinner
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.all(10.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 10),
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: events.length,
                            itemBuilder: (context, index) {
                              final event = events[index];
                              final gradient = cardGradients[index % cardGradients.length];
                              return Card(
                                elevation: 4,
                                margin: EdgeInsets.symmetric(
                                  vertical: MediaQuery.of(context).size.height * 0.008,
                                  horizontal: MediaQuery.of(context).size.width * 0.02,
                                ),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(15),
                                    gradient: gradient,
                                  ),
                                  child: ListTile(
                                    title: Text(
                                      event.name,
                                      style: TextStyle(
                                        fontSize: MediaQuery.of(context).size.width * 0.045,
                                        color: Colors.white,
                                      ),
                                    ),
                                    subtitle: Text(
                                      DateFormat('dd-MM-yyyy – hh:mm a').format(event.date),
                                      style: TextStyle(
                                        fontSize: MediaQuery.of(context).size.width * 0.04,
                                        color: Colors.white70,
                                      ),
                                    ),
                                    trailing: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.2),
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.2),
                                            spreadRadius: 1,
                                            blurRadius: 4,
                                            offset: Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      padding: const EdgeInsets.all(8.0),
                                      child: const Icon(
                                        Icons.chevron_right,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ),
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => CertificateDetailPage(event: event),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                );
              }
            }
          },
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
          indicatorColor: Color(0xffb1c8f2), // optional
          backgroundColor: Theme.of(context).colorScheme.surface,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,// optional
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
      margin: EdgeInsets.symmetric(
        vertical: screenSize.height * 0.005,
        horizontal: screenSize.width * 0.04,
      ),
      padding: EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 2,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // First line (title placeholder)
                Container(
                  height: 16,
                  width: 140,
                  color: Colors.white,
                ),
                const SizedBox(height: 20), // leave more space for icon in between
                // Second line (subtitle placeholder)
                Container(
                  height: 12,
                  width: 250,
                  color: Colors.white,
                ),
              ],
            ),
            // Circular trailing icon placeholder, positioned between the two lines
            Positioned(
              top: 9, // Adjust as needed to align between line 1 and 2
              right: 15,
              child: Container(
                height: 35,
                width: 35, // Same as height
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle, // Ensures a perfect circle
                ),
              ),
            ),
          ],
        ),
      ),
    );

  }
}
