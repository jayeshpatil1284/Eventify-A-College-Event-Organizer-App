import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'my_events_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PastEventDetailPage extends StatefulWidget {
  final Event event;

  // Constructor to accept the event
  PastEventDetailPage({required this.event});

  @override
  _PastEventDetailPageState createState() => _PastEventDetailPageState();
}

class _PastEventDetailPageState extends State<PastEventDetailPage> {
  final _formKey = GlobalKey<FormState>();

  // Variables to store the ratings and feedback
  int eventRating = 0;
  int speakerRating = 0;
  String? eventContentRelevance;
  String? eventMaterials;
  String? interactionOpportunities;
  String mostValuableTakeaway = '';
  String leastUsefulPart = '';
  String? wouldAttendAgain;
  String additionalComments = '';

  bool isFeedbackSubmitted = false;
  bool isLoading = false; // To control the loading state


  // TextEditingController for text fields to persist data
  TextEditingController eventFeedbackController = TextEditingController();
  TextEditingController mostValuableTakeawayController = TextEditingController();
  TextEditingController leastUsefulPartController = TextEditingController();
  TextEditingController additionalCommentsController = TextEditingController();

  // Helper method to check if all the fields are filled
  bool _isFormFilled() {
    return eventRating > 0 &&
        speakerRating > 0 &&
        eventContentRelevance != null &&
        eventMaterials != null &&
        interactionOpportunities != null &&
        mostValuableTakeawayController.text.isNotEmpty &&
        leastUsefulPartController.text.isNotEmpty &&
        wouldAttendAgain != null &&
        eventFeedbackController.text.isNotEmpty&&
        additionalCommentsController.text.isNotEmpty;  // Ensure Question  is filled
  }

  // Helper method to build the star rating row
  Widget _buildRatingRow(String title, int rating, Function(int) onRatingChanged) {
    return Container(
      padding: EdgeInsets.all(16.0),
      margin: EdgeInsets.symmetric(vertical: 8.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 2,
            blurRadius: 5,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          Row(
            children: List.generate(5, (index) {
              return IconButton(
                icon: Icon(
                  index < rating ? Icons.star : Icons.star_border,
                  color: Colors.yellow[700],
                ),
                onPressed: () {
                  onRatingChanged(index + 1);
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    // Dispose of the controllers when the widget is disposed of
    eventFeedbackController.dispose();
    mostValuableTakeawayController.dispose();
    leastUsefulPartController.dispose();
    additionalCommentsController.dispose();
    super.dispose();
  }

  // Method to submit feedback to Firestore
  Future<void> _submitFeedback() async {
    setState(() {
      isLoading = true; // Start loading
    });

    try {
      // Reference to the Firestore collection
      CollectionReference feedbackRef = FirebaseFirestore.instance.collection('Feedback');

      // Create or get existing event document
      DocumentReference eventDocRef = feedbackRef.doc(widget.event.eventId);

      // Create a document for the student's feedback
      // Assuming `studentZPRN` is some unique student identifier
      String studentZPRN = widget.event.studentZPRN; // Replace with actual ZPRN
      DocumentReference studentDocRef = eventDocRef.collection('Student Feedback').doc(studentZPRN);

      // Prepare the data to be saved
      Map<String, dynamic> feedbackData = {
        'eventRating': eventRating,
        'speakerRating': speakerRating,
        'eventContentRelevance': eventContentRelevance,
        'eventMaterials': eventMaterials,
        'interactionOpportunities': interactionOpportunities,
        'mostValuableTakeaway': mostValuableTakeawayController.text,
        'leastUsefulPart': leastUsefulPartController.text,
        'wouldAttendAgain': wouldAttendAgain,
        'additionalComments': additionalCommentsController.text,
      };

      // Set data in Firestore
      await studentDocRef.set(feedbackData, SetOptions(merge: true));

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Feedback submitted successfully!')));
      // Optionally, navigate back to the previous screen or another page
      Navigator.pop(context);
    } catch (e) {
      // Handle errors
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }finally {
      setState(() {
        isLoading = false; // Stop loading
      });
    }
  }

  // Method to check if feedback has already been submitted
  Future<void> _checkFeedbackStatus() async {
    setState(() {
      isLoading = true; // Start loading
    });

    try {
      // Reference to the Firestore collection
      CollectionReference feedbackRef = FirebaseFirestore.instance.collection('Feedback');
      DocumentReference eventDocRef = feedbackRef.doc(widget.event.eventId);
      String studentZPRN = widget.event.studentZPRN;

      // Check if the student feedback exists
      DocumentReference studentDocRef = eventDocRef.collection('Student Feedback').doc(studentZPRN);

      // Get the document to check if it exists
      DocumentSnapshot snapshot = await studentDocRef.get();

      if (snapshot.exists) {
        // If the document exists, feedback has already been submitted
        setState(() {
          isFeedbackSubmitted = true;
        });
      } else {
        // If the document doesn't exist, feedback has not been submitted
        setState(() {
          isFeedbackSubmitted = false;
        });
      }
    } catch (e) {
      // Handle errors
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }finally {
      setState(() {
        isLoading = false; // Stop loading
      });
    }
  }

  @override
  void initState() {
    super.initState();
    // Check if feedback has already been submitted
    _checkFeedbackStatus();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('Feedback Form'),
        backgroundColor: Color(0xff5a7ccf),
        titleSpacing: 0,
      ),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: isLoading
            ? Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
          ), // Show loading indicator
        ) : isFeedbackSubmitted
            ? Center(
          child: Text(
            'Feedback already submitted!',
            style: TextStyle(fontSize: 18, color: Colors.black),
          ),
        )
            : Form(
          key: _formKey,
          child: ListView(
            children: [
              // Overall experience rating
              _buildRatingRow(
                '1. How would you rate the overall experience of the event?',
                eventRating,
                    (rating) {
                  setState(() {
                    eventRating = rating;
                  });
                },
              ),
              SizedBox(height: 16),

              // Event organization and logistics
              Container(
                padding: EdgeInsets.all(16.0),
                margin: EdgeInsets.symmetric(vertical: 8.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.2),
                      spreadRadius: 2,
                      blurRadius: 5,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('2. How satisfied were you with the event\'s organization and logistics?',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    TextFormField(
                      controller: eventFeedbackController,
                      decoration: InputDecoration(hintText: 'Please provide your feedback here'),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'This field is required';
                        }
                        return null;
                      },
                      onChanged: (value) {
                        setState(() {});
                      },
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16),

              // Content relevance
              Container(
                padding: EdgeInsets.all(16.0),
                margin: EdgeInsets.symmetric(vertical: 8.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.2),
                      spreadRadius: 2,
                      blurRadius: 5,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('3. Was the content of the event relevant to your interests and needs?',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    Column(
                      children: [
                        RadioListTile<String>(
                          title: Text('Yes'),
                          value: 'Yes',
                          groupValue: eventContentRelevance,
                          onChanged: (value) {
                            setState(() {
                              eventContentRelevance = value;
                            });
                          },
                          activeColor: Color(0xff5a7ccf),
                        ),
                        RadioListTile<String>(
                          title: Text('No'),
                          value: 'No',
                          groupValue: eventContentRelevance,
                          onChanged: (value) {
                            setState(() {
                              eventContentRelevance = value;
                            });
                          },
                          activeColor: Color(0xff5a7ccf),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16),

              // Speaker rating
              _buildRatingRow(
                '4. How engaging and effective were the speakers/presenters?',
                speakerRating,
                    (rating) {
                  setState(() {
                    speakerRating = rating;
                  });
                },
              ),
              SizedBox(height: 16),

              // Event materials feedback
              Container(
                padding: EdgeInsets.all(16.0),
                margin: EdgeInsets.symmetric(vertical: 8.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.2),
                      spreadRadius: 2,
                      blurRadius: 5,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('5. Were the event materials (slides, handouts, etc.) helpful and informative?',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    Column(
                      children: [
                        RadioListTile<String>(
                          title: Text('Yes'),
                          value: 'Yes',
                          groupValue: eventMaterials,
                          onChanged: (value) {
                            setState(() {
                              eventMaterials = value;
                            });
                          },
                          activeColor: Color(0xff5a7ccf),
                        ),
                        RadioListTile<String>(
                          title: Text('No'),
                          value: 'No',
                          groupValue: eventMaterials,
                          onChanged: (value) {
                            setState(() {
                              eventMaterials = value;
                            });
                          },
                          activeColor: Color(0xff5a7ccf),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16),

              // Interaction opportunities feedback
              Container(
                padding: EdgeInsets.all(16.0),
                margin: EdgeInsets.symmetric(vertical: 8.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.2),
                      spreadRadius: 2,
                      blurRadius: 5,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('6. Did you feel the event provided enough opportunities for interaction or networking?',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    Column(
                      children: [
                        RadioListTile<String>(
                          title: Text('Yes'),
                          value: 'Yes',
                          groupValue: interactionOpportunities,
                          onChanged: (value) {
                            setState(() {
                              interactionOpportunities = value;
                            });
                          },
                          activeColor: Color(0xff5a7ccf),
                        ),
                        RadioListTile<String>(
                          title: Text('No'),
                          value: 'No',
                          groupValue: interactionOpportunities,
                          onChanged: (value) {
                            setState(() {
                              interactionOpportunities = value;
                            });
                          },
                          activeColor: Color(0xff5a7ccf),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16),

              // Most valuable takeaway
              Container(
                padding: EdgeInsets.all(16.0),
                margin: EdgeInsets.symmetric(vertical: 8.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.2),
                      spreadRadius: 2,
                      blurRadius: 5,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('7. What was the most valuable takeaway from the event?',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    TextFormField(
                      controller: mostValuableTakeawayController,
                      decoration: InputDecoration(hintText: 'Share your takeaway'),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'This field is required';
                        }
                        return null;
                      },
                      onChanged: (value) {
                        setState(() {
                          mostValuableTakeaway = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16),

              // Least useful part of the event
              Container(
                padding: EdgeInsets.all(16.0),
                margin: EdgeInsets.symmetric(vertical: 8.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.2),
                      spreadRadius: 2,
                      blurRadius: 5,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('8. What part of the event was least useful to you?',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    TextFormField(
                      controller: leastUsefulPartController,
                      decoration: InputDecoration(hintText: 'Let us know what could be improved'),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'This field is required';
                        }
                        return null;
                      },
                      onChanged: (value) {
                        setState(() {
                          leastUsefulPart = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16),

              // Would attend again
              Container(
                padding: EdgeInsets.all(16.0),
                margin: EdgeInsets.symmetric(vertical: 8.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.2),
                      spreadRadius: 2,
                      blurRadius: 5,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('9. Would you attend a similar event in the future?',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    Column(
                      children: [
                        RadioListTile<String>(
                          title: Text('Yes'),
                          value: 'Yes',
                          groupValue: wouldAttendAgain,
                          onChanged: (value) {
                            setState(() {
                              wouldAttendAgain = value;
                            });
                          },
                          activeColor: Color(0xff5a7ccf),
                        ),
                        RadioListTile<String>(
                          title: Text('No'),
                          value: 'No',
                          groupValue: wouldAttendAgain,
                          onChanged: (value) {
                            setState(() {
                              wouldAttendAgain = value;
                            });
                          },
                          activeColor: Color(0xff5a7ccf),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16),

              // Additional comments
              Container(
                padding: EdgeInsets.all(16.0),
                margin: EdgeInsets.symmetric(vertical: 8.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.2),
                      spreadRadius: 2,
                      blurRadius: 5,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('10. Any additional comments or suggestions?',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    TextFormField(
                      controller: additionalCommentsController,
                      decoration: InputDecoration(hintText: 'Your comments here'),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'This field is required';
                        }
                        return null;
                      },
                      onChanged: (value) {
                        setState(() {
                          additionalComments = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16),

              // Submit Button
              ElevatedButton(
                onPressed: _isFormFilled()
                    ? () {
                  _submitFeedback(); // Call the method to submit feedback
                }
                    : null,
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30), // Rounded corners
                  ),
                  backgroundColor: Color(0xff000000), // Custom background color
                ),
                child: Text(
                  'Submit Feedback',
                  style: TextStyle(
                    fontSize: 18, // Font size for button text
                    fontWeight: FontWeight.bold, // Bold text
                    color: Colors.white, // Text color
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
