import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'student_dashboard.dart'; // Import your ExplorePage
import 'student_profile_page.dart'; // Import your ProfilePage
import 'my_certificates_page.dart'; // Import your MyCertificatesPage
import 'notifications_page.dart'; // Import your NotificationsPage
import 'registered_event_detail_page.dart'; // Import the Registered Event Detail Page
import 'past_event_detail_page.dart'; // Import the Past Event Detail Page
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
  final String studentZPRN; // Student's ZPRN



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
    required this.studentZPRN, // Add this field in the constructor

  });
}

class MyEventsPage extends StatefulWidget {
  @override
  _MyEventsPageState createState() => _MyEventsPageState();
}

class _MyEventsPageState extends State<MyEventsPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool isLoading = true; // This will track the loading state
  List<Event> events = [];


  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _checkProfileExistence(); // Call the method to check profile existence
    _fetchUserRegisteredEvents(); // Fetch the registered events for the user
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
      String studentDocId = studentSnapshot.id;
      print("Student document found with ID: $studentDocId");

      // Now fetch the ZPRN of the student
      String zprn = studentSnapshot['ZPRN']; // Assuming 'ZPRN' field exists in the student document
      print("Student's ZPRN: $zprn");

      // Query the Event Registration collection for all events
      QuerySnapshot eventsQuery = await FirebaseFirestore.instance
          .collection('Event Registration') // Collection where events are stored
          .get();

      List<Event> userRegisteredEvents = [];
      print("Fetched ${eventsQuery.docs.length} events from Event Registration.");

      // Loop through each event in the Event Registration collection
      for (var eventDoc in eventsQuery.docs) {
        // Check if the student is registered for this event by looking in the 'Student Registration' sub-collection
        DocumentReference studentRegDoc = FirebaseFirestore.instance
            .collection('Event Registration')
            .doc(eventDoc.id) // Specific event document
            .collection('Student Registration') // The 'Student Registration' sub-collection
            .doc(zprn); // Check for a document with the ZPRN as the document ID

        DocumentSnapshot studentRegSnapshot = await studentRegDoc.get();
        print("Checked student registration for event: ${eventDoc['eventId']}, found ${studentRegSnapshot.exists ? 'registered' : 'not registered'}.");

        // If the student is registered for this event
        if (studentRegSnapshot.exists) {
          print("Student is registered for event: ${eventDoc['eventId']}");

          // Retrieve event details from the Events collection using the event ID
          String eventId = eventDoc.id; // Event ID (document ID from Event Registration)

          // Fetch the full event details from the Events collection
          DocumentSnapshot eventDetailsSnapshot = await FirebaseFirestore.instance
              .collection('Events') // Events collection where detailed event data is stored
              .doc(eventId) // Use the eventId to fetch the document from the Events collection
              .get();

          if (eventDetailsSnapshot.exists) {
            // Retrieve event details from the 'Events' collection
            String eventTitle = eventDetailsSnapshot['title']; // Assuming 'title' field exists
            String eventImage = eventDetailsSnapshot['image'] ?? "images/default.png";
            String eventLocation = eventDetailsSnapshot['location'] ?? "TBD";
            String eventOrganizer = eventDetailsSnapshot['organizedBy'] ?? "Unknown Organizer";
            String eventDescription = eventDetailsSnapshot['description'] ?? "No description available.";
            String registrationEndDate = eventDetailsSnapshot['registrationEndDate'] ?? "Not specified";
            String registrationEndTime = eventDetailsSnapshot['registrationEndTime'] ?? "Not specified";

            // Convert the date string (yyyy-MM-dd) to a DateTime object
            String eventDateString = eventDetailsSnapshot['date']; // 'date' as a String, e.g. "2025-03-01"
            DateTime eventDate = DateFormat('yyyy-MM-dd').parse(eventDateString); // Convert string to DateTime

            // Retrieve the time string (e.g., "11:00 AM")
            String eventTimeString = eventDetailsSnapshot['time']; // 'time' as a String, e.g. "11:00 AM"

            // Parse the time using the DateFormat class (use the correct pattern for AM/PM time)
            DateTime eventTime = DateFormat('hh:mm a').parse(eventTimeString); // Parse "11:00 AM"

            // Combine the date and time by creating a new DateTime object
            // Use the eventDate for the date, and the eventTime for the time part
            DateTime eventDateTime = DateTime(
              eventDate.year,
              eventDate.month,
              eventDate.day,
              eventTime.hour,
              eventTime.minute,
            );

            // Fetch the student's name from the 'Student Registration' sub-collection
            String studentName = studentRegSnapshot['Name'] ?? "Unknown"; // Assuming 'name' field exists in the Student Registration doc
            String studentZPRN = studentRegSnapshot['ZPRN'] ?? "Unknown"; // Fetching 'ZPRN' field here

            // Add event details to the list of user registered events
            userRegisteredEvents.add(Event(
              name: eventTitle,
              date: eventDateTime, // Use the combined DateTime
              isRegistered: true,
              eventId: eventId,
              eventImage: eventImage,
              eventLocation: eventLocation,
              eventOrganizer: eventOrganizer,
              eventDescription: eventDescription,
              registrationEndDate: registrationEndDate,
              registrationEndTime: registrationEndTime,
              studentName: studentName,
              studentZPRN: studentZPRN, // Add this field to Event class if needed

            ));

            print("Event details added for: $eventTitle");
          } else {
            print("Event details not found for event ID: $eventId");
          }
        } else {
          print("Student is NOT registered for event with ID: ${eventDoc.id}");
        }
      }

      // Filter to only show upcoming events, using date only comparison
      setState(() {
        events = userRegisteredEvents; // Include all registered events, both past and upcoming
        isLoading = false;
        print("Total registered events fetched: ${events.length}");
      });

      // Switch to "Past Events" tab only if there are no upcoming (registered) events
      if (registeredEvents.isEmpty && pastRegisteredEvents.isNotEmpty) {
        _tabController.index = 1;
      }


      print("User's registered events fetched successfully.");
    } catch (e) {
      print("Error fetching registered events: $e");
      setState(() {
        isLoading = false; // Set loading state to false in case of error
      });
    }
  }

  List<Event> get registeredEvents =>
      events.where((event) {
        // Compare only the date part, ignoring the time
        DateTime now = DateTime.now();
        return event.isRegistered &&
            (event.date.year > now.year ||
                (event.date.year == now.year &&
                    event.date.month > now.month) ||
                (event.date.year == now.year &&
                    event.date.month == now.month &&
                    event.date.day >= now.day));
      }).toList();

  List<Event> get pastRegisteredEvents =>
      events.where((event) {
        // Compare only the date part, ignoring the time
        DateTime now = DateTime.now();
        return event.isRegistered &&
            (event.date.year < now.year ||
                (event.date.year == now.year &&
                    event.date.month < now.month) ||
                (event.date.year == now.year &&
                    event.date.month == now.month &&
                    event.date.day < now.day));
      }).toList();

  Future<void> _refreshEvents() async {
    await Future.delayed(Duration(seconds: 1));
    setState(() {});
  }

  void _onNavItemTapped(int index) {
    if (index != 2) {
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
    LinearGradient(
      colors: [Colors.blueAccent, Colors.lightBlueAccent],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    LinearGradient(
      colors: [Colors.purple, Colors.deepPurpleAccent],
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
    ),
    LinearGradient(
      colors: [Colors.orange, Colors.deepOrangeAccent],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ),
    LinearGradient(
      colors: [Colors.teal, Colors.cyan],
      begin: Alignment.bottomLeft,
      end: Alignment.topRight,
    ),
  ];


  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;

    // Make the PreferredSize responsive based on screen height
    final preferredHeight = screenSize.height * 0.04;

    return WillPopScope(
      onWillPop: () async {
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
        return false; // Prevent the default back action
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: Text('My Events'),
          titleSpacing: 0,
          automaticallyImplyLeading: false, // This removes the back arrow
          centerTitle: true, // This centers the title
          backgroundColor: Color(0xff5a7ccf), // AppBar color for the title
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(preferredHeight), // Responsive height
            child: Container(
              color: Colors.white, // Set the background color of the TabBar to white
              child: TabBar(
                controller: _tabController,
                indicatorColor: Colors.black,
                labelColor: Color(0xff5a7ccf),
                unselectedLabelColor: Colors.black38,
                tabs: [
                  Tab(text: 'Registered Events'),
                  Tab(text: 'Past Events'),
                ],
              ),
            ),
          ),
        ),
        body: Padding(
          padding: EdgeInsets.only(top: screenSize.height * 0.01),
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildEventList(registeredEvents, screenSize),
              _buildEventList(pastRegisteredEvents, screenSize),
            ],
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: 2,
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

  Widget _buildEventList(List<Event> events, Size screenSize) {
    return RefreshIndicator(
      onRefresh: _fetchUserRegisteredEvents,
      color: Colors.black,                 // Spinner color
      backgroundColor: Colors.white,// Pull-to-refresh calls actual fetch
      child: isLoading
          ? ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(), // Required for pull even when loading
        itemCount: 5, // Number of shimmer items
        itemBuilder: (context, index) => const ShimmerNotificationItem(),
      )
          : events.isEmpty
          ? ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.7,
            child: const Center(
              child: Text(
                "No events found.",
                style: TextStyle(fontSize: 20, color: Colors.black),
              ),
            ),
          ),
        ],
      )
          : ListView.builder(
        itemCount: events.length,
        itemBuilder: (context, index) {
          return Card(
            elevation: 4,
            margin: EdgeInsets.symmetric(
              vertical: screenSize.height * 0.005,
              horizontal: screenSize.width * 0.04,
            ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                gradient: cardGradients[index % cardGradients.length],
              ),
              child: ListTile(
                title: Text(
                  events[index].name,
                  style: TextStyle(
                    fontSize: screenSize.width * 0.045,
                    color: Colors.white, // Text in white for contrast
                  ),
                ),
                subtitle: Text(
                  DateFormat('dd-MM-yyyy – hh:mm a').format(events[index].date),
                  style: TextStyle(
                    fontSize: screenSize.width * 0.04,
                    color: Colors.white70,
                  ),
                ),
                trailing: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.3), // semi-transparent white circle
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
                  DateTime eventDate = events[index].date;
                  DateTime currentDate = DateTime.now();
                  DateTime eventDateOnly = DateTime(eventDate.year, eventDate.month, eventDate.day);
                  DateTime currentDateOnly = DateTime(currentDate.year, currentDate.month, currentDate.day);

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) {
                        return eventDateOnly.isBefore(currentDateOnly)
                            ? PastEventDetailPage(event: events[index])
                            : RegisteredEventDetailPage(event: events[index]);
                      },
                    ),
                  );
                },
              ),
            ),
          );
        },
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