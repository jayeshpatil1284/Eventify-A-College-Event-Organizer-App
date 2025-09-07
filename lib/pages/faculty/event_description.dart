import 'dart:ui';

import 'package:eventify/pages/faculty/explorePage.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';

class GlassyCard extends StatelessWidget {
  final Widget child;
  const GlassyCard({required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 3, // Adjust as needed
      borderRadius: BorderRadius.circular(12),

      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xff5a7ccf).withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xff5a7ccf).withOpacity(0.3),
                width: 1.5,
              ),
            ),
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    );
  }
}


class EventDescriptionPage extends StatelessWidget {
  final String eventId;

  const EventDescriptionPage({super.key, required this.eventId});

  Future<Map<String, dynamic>?> _fetchEventDetails() async {
    try {
      DocumentSnapshot eventDoc = await FirebaseFirestore.instance
          .collection('Events')
          .doc(eventId)
          .get();

      if (eventDoc.exists) {
        return eventDoc.data() as Map<String, dynamic>;
      } else {
        return null; // Event not found
      }
    } catch (e) {
      print("Error fetching event: $e");
      return null;
    }
  }

  Future<void> _registerForEvent(BuildContext context) async {
    try {
      // Get current user's email
      User? user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        // Handle user not being logged in (you may want to log them in or show an error)
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("User Not Logged In!"),
            content: const Text("Please log in to register."),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  "Close",
                  style: TextStyle(color: Colors.blue),
                ),
              ),
            ],
          ),
        );
        return;
      }

      String userEmail = user.email ?? '';  // Get the user's email

      // Fetch the student's ZPRN from the Students collection
      QuerySnapshot studentSnapshot = await FirebaseFirestore.instance
          .collection('students')
          .where('Email', isEqualTo: userEmail)
          .limit(1)
          .get();

      if (studentSnapshot.docs.isEmpty) {
        // No student document found for this email
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Student Not Found!"),
            content: const Text("Your student information could not be found."),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  "Close",
                  style: TextStyle(color: Colors.blue),
                ),
              ),
            ],
          ),
        );
        return;
      }

      // Get the ZPRN from the student's document
      String zprn = studentSnapshot.docs.first['ZPRN'];
      // Fetch the student's Profile subcollection to get Roll Number and Name
      DocumentReference profileRef = FirebaseFirestore.instance
          .collection('students')
          .doc(studentSnapshot.docs.first.id)
          .collection('Profile')
          .doc('Profile');  // Assuming there's only one document under Profile

      DocumentSnapshot profileSnapshot = await profileRef.get();

      if (!profileSnapshot.exists) {
        // No profile document found
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Profile Not Found!"),
            content: const Text("Your profile information could not be found."),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  "Close",
                  style: TextStyle(color: Colors.blue),
                ),
              ),
            ],
          ),
        );
        return;
      }

      // Extract Roll Number and Name from the Profile document
      String rollNumber = profileSnapshot['Roll Number'] ?? 'N/A';
      String name = profileSnapshot['Name'] ?? 'N/A';

      // Check if the registration for this event already exists in Student Registration
      DocumentReference studentRegistrationRef = FirebaseFirestore.instance
          .collection('Event Registration')
          .doc(eventId)
          .collection('Student Registration')
          .doc(zprn);  // The document ID is the ZPRN

      DocumentSnapshot studentRegistrationDoc = await studentRegistrationRef.get();

      if (studentRegistrationDoc.exists) {
        // If document exists, show message (user already registered)
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Already Registered!"),
            content: const Text("You are already registered for this event."),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  "Close",
                  style: TextStyle(color: Colors.blue),
                ),
              ),
            ],
          ),
        );
      } else {
        // Check if the registration for this event already exists
        DocumentReference registrationRef = FirebaseFirestore.instance
            .collection('Event Registration')
            .doc(eventId);

        DocumentSnapshot registrationDoc = await registrationRef.get();

        if (!registrationDoc.exists) {
          // If registration doesn't exist, create it
          await registrationRef.set({
            'eventId': eventId,
            'registrationTime': FieldValue.serverTimestamp(),
          });
        }

        // If no document exists for the student in 'Student Registration', create it
        await studentRegistrationRef.set({
          'studentId': user.uid,  // You can store user UID as the student ID
          'ZPRN': zprn,
          'Name': name,  // Store the student's name
          'Roll Number': rollNumber,  // Store the student's roll number
          'registrationTime': FieldValue.serverTimestamp(),
          'attendance': 'Absent',  // Default attendance value
        });

        // Show success dialog
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            titleTextStyle: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            contentTextStyle: Theme.of(context).textTheme.bodyMedium,
            title: const Text("Registration Successful!"),
            content: const Text("You have successfully registered for the event."),
            actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text("Close"),
              ),
            ],
          ),
        );

      }
    } catch (e) {
      print("Error registering for event: $e");

      // Show error dialog if something goes wrong
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Registration Failed!"),
          content: Text("An error occurred: $e"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                "Close",
                style: TextStyle(color: Colors.blue),
              ),
            ),
          ],
        ),
      );
    }
  }


  bool _isRegistrationClosed(String registrationEndDate, String registrationEndTime) {
    try {
      // Get the current date and time
      DateTime currentDateTime = DateTime.now();
      print("Current Date and Time: $currentDateTime");

      // Combine the registration end date and time into a single string
      String registrationEndString = "$registrationEndDate $registrationEndTime";
      print("Registration End DateTime String: $registrationEndString");

      // Parse the combined string into a DateTime object using the correct format
      DateTime registrationEndDateTime = DateFormat('yyyy-MM-dd hh:mm a').parse(registrationEndString);
      print("Registration End DateTime: $registrationEndDateTime");

      // Check if the current time is after the registration end time
      return currentDateTime.isAfter(registrationEndDateTime); // Returns true if current time > registration end time
    } catch (e) {
      return false; // In case of an error (e.g., invalid date format), assume registration is not closed
    }
  }


  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const ExplorePage()),
        );
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xff5a7ccf),
          titleSpacing: 0.0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const ExplorePage()),
              );
            },
          ),
          title: const Text(
            'Event Details',
            style: TextStyle(color: Colors.black),
          ),
        ),
        body: FutureBuilder<Map<String, dynamic>?>(
          future: _fetchEventDetails(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData || snapshot.data == null) {
              return const Center(child: Text("Event not found"));
            }

            var eventData = snapshot.data!;
            String eventTitle = eventData['title'] ?? "Unnamed Event";
            String eventImage = eventData['image'] ?? "images/default.png";
            String eventDate = eventData['date'] ?? "Unknown Date";
            String eventTime = eventData['time'] ?? "TBD";
            String eventLocation = eventData['location'] ?? "TBD";
            String eventOrganizer = eventData['organizedBy'] ?? "Unknown Organizer";
            String eventDescription = eventData['description'] ?? "No description available.";
            String registrationEndDate = eventData['registrationEndDate'] ?? "Not specified";
            String registrationEndTime = eventData['registrationEndTime'] ?? "Not specified";

            bool isRegistrationClosed = _isRegistrationClosed(registrationEndDate, registrationEndTime);

            DateTime parsedEventDate = DateTime.parse(eventDate);
            String formattedEventDate = DateFormat('dd-MM-yyyy').format(parsedEventDate);

            DateTime parsedRegistrationEndDate;
            String formattedRegistrationEndDate;

            if (registrationEndDate != 'N/A') {
              try {
                parsedRegistrationEndDate = DateTime.parse(registrationEndDate);
                formattedRegistrationEndDate = DateFormat('dd-MM-yyyy').format(parsedRegistrationEndDate);
              } catch (e) {
                formattedRegistrationEndDate = 'Invalid date';
              }
            } else {
              formattedRegistrationEndDate = 'N/A';
            }

            return SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: GlassyCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: MediaQuery.of(context).size.width,
                            height: 200,
                            child: Image.network(
                              eventImage,
                              width: double.infinity,
                              height: 200,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Image.asset(
                                "images/default.png",
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.only(left: 8),
                          child: Text(
                            eventTitle,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Padding(
                          padding: EdgeInsets.only(left: 8),
                          child: Text(
                            'About the Event',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            eventDescription,
                            style: const TextStyle(fontSize: 16, height: 1.5),
                            textAlign: TextAlign.justify,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Padding(
                          padding: const EdgeInsets.only(left: 8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              RichText(
                                text: TextSpan(
                                  style: const TextStyle(fontSize: 16, color: Colors.black),
                                  children: [
                                    const TextSpan(
                                      text: 'Event Timing : ',
                                      style: TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    TextSpan(
                                      text: '$formattedEventDate, $eventTime',
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              RichText(
                                text: TextSpan(
                                  style: const TextStyle(fontSize: 16, color: Colors.black),
                                  children: [
                                    const TextSpan(
                                      text: 'Location : ',
                                      style: TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    TextSpan(
                                      text: eventLocation,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              RichText(
                                text: TextSpan(
                                  style: const TextStyle(fontSize: 16, color: Colors.black),
                                  children: [
                                    const TextSpan(
                                      text: 'Organized by : ',
                                      style: TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    TextSpan(
                                      text: eventOrganizer,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.only(left: 8.0),
                          child: RichText(
                            text: TextSpan(
                              style: const TextStyle(fontSize: 16, color: Colors.black),
                              children: [
                                const TextSpan(
                                  text: 'Registration Ends On : ',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                TextSpan(
                                  text: '$formattedRegistrationEndDate @ $registrationEndTime',
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        // if (!isRegistrationClosed)
                        //   Center(
                        //     child: SlideToRegisterButton(
                        //       onRegister: () {
                        //         _registerForEvent(context);
                        //       },
                        //       onCancel: () async {
                        //         try {
                        //           User? user = FirebaseAuth.instance.currentUser;
                        //           if (user == null) {
                        //             _showDialog(context, "User Not Logged In!", "Please log in to cancel registration.");
                        //             return;
                        //           }

                        //           String userEmail = user.email ?? '';
                        //           QuerySnapshot studentSnapshot = await FirebaseFirestore.instance
                        //               .collection('students')
                        //               .where('Email', isEqualTo: userEmail)
                        //               .limit(1)
                        //               .get();

                        //           if (studentSnapshot.docs.isEmpty) {
                        //             _showDialog(context, "Student Not Found!", "Your student information could not be found.");
                        //             return;
                        //           }

                        //           String zprn = studentSnapshot.docs.first['ZPRN'];

                        //           DocumentReference studentRegistrationRef = FirebaseFirestore.instance
                        //               .collection('Event Registration')
                        //               .doc(eventId)
                        //               .collection('Student Registration')
                        //               .doc(zprn);

                        //           DocumentSnapshot studentRegistrationDoc = await studentRegistrationRef.get();

                        //           if (studentRegistrationDoc.exists) {
                        //             await studentRegistrationRef.delete();
                        //             _showDialog(context, "Registration Canceled!", "You have successfully canceled your registration.");
                        //           } else {
                        //             _showDialog(context, "Registration Not Found!", "No registration found for this event.");
                        //           }
                        //         } catch (e) {
                        //           _showDialog(context, "Error!", "An error occurred while canceling registration: $e");
                        //         }
                        //       },
                        //     ),
                        //   ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }


// Helper to show dialogs
  void _showDialog(BuildContext context, String title, String content) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
        titleTextStyle: Theme.of(context).textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.bold,
        ),
        contentTextStyle: Theme.of(context).textTheme.bodyMedium,
        title: Text(title),
        content: Text(content),
        actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.black, // button color
              foregroundColor: Colors.white, // text/icon color
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text("Close"),
          ),
        ],
      ),
    );
  }



  Widget _buildInfoRow(String label, String value) {
    return Row(
      children: [
        Text(
          "$label $value",
          style: const TextStyle(fontSize: 16),
        ),
      ],
    );
  }
}