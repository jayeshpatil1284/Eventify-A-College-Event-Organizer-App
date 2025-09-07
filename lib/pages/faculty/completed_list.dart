//completed_list.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:eventify/pages/faculty/SkeletonLoader.dart';
import 'package:eventify/pages/faculty/completedEventDesc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'add.dart';
import 'explorePage.dart';
import 'profile_page.dart';

class CompletedList extends StatefulWidget {
  const CompletedList({super.key});

  @override
  CompletedEventsPage createState() => CompletedEventsPage();
}

class CompletedEventsPage extends State<CompletedList> {
  List<Map<String, String>> completedEvents = [];
  bool isLoading = true;

  int _selectedIndex = 2; // 🔧 Added index for bottom navigation

  @override
  void initState() {
    super.initState();
    fetchCompletedEvents();
  }

  // Future<void> fetchCompletedEvents() async {
  //   try {
  //     FirebaseFirestore firestore = FirebaseFirestore.instance;
  //     DateTime currentDate = DateTime.now();

  //     QuerySnapshot eventRegistrationSnapshot =
  //         await firestore.collection('Event Registration').get();

  //     List<Map<String, String>> eventsList = [];

  //     for (var doc in eventRegistrationSnapshot.docs) {
  //       String eventId = doc.id;

  //       DocumentSnapshot eventDoc =
  //           await firestore.collection('Events').doc(eventId).get();

  //       if (eventDoc.exists) {
  //         String title = eventDoc['title'];
  //         String date = eventDoc['date'];
  //         String id = eventId;

  //         DateTime eventDate = DateFormat('yyyy-MM-dd').parse(date);

  //         if (eventDate.isBefore(currentDate)) {
  //           eventsList.add({"title": title, "date": date, "id": id});
  //         }
  //       }
  //     }

  //     setState(() {
  //       completedEvents = eventsList;
  //       isLoading = false;
  //     });
  //   } catch (e) {
  //     print("Error fetching events: $e");
  //     setState(() {
  //       isLoading = false;
  //     });
  //   }
  // }

  Future<void> fetchCompletedEvents() async {
    try {
      FirebaseFirestore firestore = FirebaseFirestore.instance;
      DateTime currentDate = DateTime.now();
      List<Map<String, String>> eventsList = [];

      QuerySnapshot eventRegistrationSnapshot =
      await firestore.collection('Event Registration').get();

      for (var doc in eventRegistrationSnapshot.docs) {
        String eventId = doc.id;
        DocumentSnapshot eventDoc =
        await firestore.collection('Events').doc(eventId).get();

        if (eventDoc.exists) {
          String title = eventDoc['title'];
          String date = eventDoc['date'];
          String id = eventId;

          User? user = FirebaseAuth.instance.currentUser;

          String userEmail = user?.email ?? "";
          // log("Fetching data for user with email: $userEmail"); // Use log for debugging

          // Fetch the ZPRN from the relevant collection (assuming 'faculties' or 'Users')
          QuerySnapshot facultyQuery = await FirebaseFirestore.instance
              .collection('faculties')
              .where('Email', isEqualTo: userEmail)
              .limit(1)
              .get();

          if (facultyQuery.docs.isEmpty) {
            // log("No faculty document found for email: $userEmail to fetch ZPRN.");
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("User ZPRN not found.")),
              );
            }
            return;
          }

          DocumentSnapshot facultySnapshot = facultyQuery.docs.first;
          // String? zprn = facultySnapshot['ZPRN'];
          String createdBy =
          facultySnapshot['ZPRN']; // 👈 add this field to your DB

          DateTime eventDate = DateFormat('yyyy-MM-dd').parse(date);

          // Filter logic here
          if (eventDate.isBefore(currentDate)) {
            if (filterOption == 'All Events') {
              eventsList.add({"title": title, "date": date, "id": id});
            } else if (filterOption == 'My Events') {
              // Replace 'yourFacultyId' with actual faculty ID (from login/session)
              if (createdBy == 'yourFacultyId') {
                eventsList.add({"title": title, "date": date, "id": id});
              }
            }
          }
        }
      }

      setState(() {
        completedEvents = eventsList;
        isLoading = false;
      });
    } catch (e) {
      print("Error fetching events: $e");
      setState(() {
        isLoading = false;
      });
    }
  }

  void _onItemTapped(int index) {
    if (index != 2) {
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

  String filterOption = 'My Events'; // Default selection

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;

    return WillPopScope(
      onWillPop: () async {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => ExplorePage()),
        );
        return true;
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Color(0xff5a7ccf), // Themed AppBar background
          foregroundColor: Colors.black,
          title: Text(
            "Completed Events",
            style: TextStyle(fontSize: screenWidth * 0.05),
          ),
          centerTitle: true,
          automaticallyImplyLeading: false,
        ),
        body: isLoading
            ? const Center(child: SkeletonLoader())
            : Column(
          children: [
            // Always show dropdown
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: DropdownButton<String>(
                value: filterOption,
                items: ['My Events', 'All Events'].map((option) {
                  return DropdownMenuItem<String>(
                    value: option,
                    child: Text(option),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    filterOption = value!;
                    isLoading = true;
                  });
                  fetchCompletedEvents(); // Refetch based on filter
                },
              ),
            ),

            // Conditionally show message or list
            Expanded(
              child: completedEvents.isEmpty
                  ? const Center(
                child: Text(
                  "No completed events",
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
              )
                  : ListView.builder(
                itemCount: completedEvents.length,
                itemBuilder: (context, index) {
                  return Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    margin: const EdgeInsets.symmetric(
                        vertical: 10, horizontal: 16),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      title: Text(
                        completedEvents[index]["title"]!,
                        style: TextStyle(
                            fontSize:
                            MediaQuery.of(context).size.width *
                                0.045,
                            fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        "Date: ${completedEvents[index]["date"]}",
                        style: TextStyle(
                            fontSize:
                            MediaQuery.of(context).size.width *
                                0.035,
                            color: Colors.grey[700]),
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios,
                          color: Color(0xff5a7ccf)),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) =>
                                  CompletedEventsDesc(
                                      event:
                                      completedEvents[index])),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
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