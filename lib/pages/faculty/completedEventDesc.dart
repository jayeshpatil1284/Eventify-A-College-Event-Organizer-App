import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:eventify/pages/faculty/completed_list.dart';
import 'package:flutter/material.dart';

class CompletedEventsDesc extends StatefulWidget {
  final Map<String, String> event;

  const CompletedEventsDesc({super.key, required this.event});

  @override
  _CompletedEventsDescState createState() => _CompletedEventsDescState();
}

class _CompletedEventsDescState extends State<CompletedEventsDesc> {
  List<Map<String, String>> students = [];
  bool isLoading = true;

  Color primaryBlue = Color(0xff5a7ccf);


  @override
  void initState() {
    super.initState();
    fetchAttendanceData();
  }

  Future<void> fetchAttendanceData() async {
    String eventId = widget.event["id"]!; // Event ID from the passed event

    try {
      // Reference to Firestore
      FirebaseFirestore firestore = FirebaseFirestore.instance;

      // Navigate to the Event Registration -> Student Registration Collection
      CollectionReference studentCollection = firestore
          .collection("Event Registration")
          .doc(eventId)
          .collection("Student Registration");

      // Fetch all students' attendance records
      QuerySnapshot snapshot = await studentCollection.get();

      List<Map<String, String>> studentList = [];

      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

        studentList.add({
          "name": data["Name"] ?? "Unknown",
          "rollNo": data["Roll Number"] ?? "Unknown",
          "status": data["attendance"] == "Present" ? "present" : "absent",
        });
      }

      setState(() {
        students = studentList;
        isLoading = false;
      });
    } catch (e) {
      print("Error fetching data: $e");
      setState(() {
        isLoading = false;
      });
    }
  }

  List<Map<String, String>> get presentStudents =>
      students.where((student) => student["status"] == "present").toList();

  List<Map<String, String>> get absentStudents =>
      students.where((student) => student["status"] == "absent").toList();

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double screenHeight = MediaQuery.of(context).size.height;
    return WillPopScope(
      //debugShowCheckedModeBanner: false,
      onWillPop: () async {
        // Navigate to the ExplorePage instead of closing the app
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => CompletedList()),
        );
        return true; // Prevent the default back button action
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
          backgroundColor: primaryBlue,
          title: Text(
            'Event Graphs',
            style: TextStyle(
                fontSize: screenWidth * 0.05,),
          ),
          centerTitle: true,
        ),
        body: isLoading
            ? Center(child: CircularProgressIndicator()) // Show loading indicator
            : Padding(
                padding: EdgeInsets.all(20),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.event["title"]!,
                        style: TextStyle(
                          fontSize: screenWidth * 0.06,
                          fontWeight: FontWeight.bold,
                          color: primaryBlue,
                        ),
                      ),
                      SizedBox(height: 10),
                      Text(
                        "Date: ${widget.event["date"]}",
                        style: TextStyle(
                          fontSize: screenWidth * 0.04,
                          color: Colors.grey,
                        ),
                      ),
                      SizedBox(height: 20),
                      Text(
                        "Event Analysis:",
                        style: TextStyle(
                          fontSize: screenWidth * 0.045,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 10),
                      Text("✔ Present Students: ${presentStudents.length}"),
                      Text("✖ Absent Students: ${absentStudents.length}"),
                      Text("👥 Total Registered: ${students.length}"),
                      SizedBox(height: 20),
                      Center(
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: primaryBlue, width: 2),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(color: Colors.grey.shade300, blurRadius: 8)
                            ],
                          ),
                          child: SizedBox(
                            width: 250,
                            height: 250,
                            child: AnimatedPieChart(
                              sectionA: presentStudents.length,
                              sectionB: absentStudents.length,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 20),
                      Text(
                        "Students Attendance:",
                        style: TextStyle(
                          fontSize: screenWidth * 0.045,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 10),
                      Center(
                        child: SizedBox(
                          height: screenHeight * 0.4,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.vertical,
                            child: Table(
                              columnWidths: {
                                0: FixedColumnWidth(screenWidth * 0.3),
                                1: FixedColumnWidth(screenWidth * 0.25),
                                2: FixedColumnWidth(screenWidth * 0.25),
                              },
                              border: TableBorder.all(color: primaryBlue),
                              children: [
                                TableRow(
                                  decoration: BoxDecoration(color: primaryBlue),
                                  children: [
                                    TableCell(
                                      child: Padding(
                                        padding: const EdgeInsets.all(8.0),
                                        child: Text(
                                          'Name',
                                          style: TextStyle(color: Colors.white),
                                        ),
                                      ),
                                    ),
                                    TableCell(
                                      child: Padding(
                                        padding: const EdgeInsets.all(8.0),
                                        child: Text(
                                          'Roll No',
                                          style: TextStyle(color: Colors.white),
                                        ),
                                      ),
                                    ),
                                    TableCell(
                                      child: Padding(
                                        padding: const EdgeInsets.all(8.0),
                                        child: Text(
                                          'Status',
                                          style: TextStyle(color: Colors.white),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                ...students.map((student) {
                                  Color statusColor =
                                      student["status"] == "present" ? Colors.green : Colors.red;
                                  String statusText =
                                      student["status"] == "present" ? "Present" : "Absent";

                                  return TableRow(
                                    children: [
                                      TableCell(
                                        child: Padding(
                                          padding: const EdgeInsets.all(8.0),
                                          child: Text(student["name"]!),
                                        ),
                                      ),
                                      TableCell(
                                        child: Padding(
                                          padding: const EdgeInsets.all(8.0),
                                          child: Text(student["rollNo"]!),
                                        ),
                                      ),
                                      TableCell(
                                        child: Padding(
                                          padding: const EdgeInsets.all(8.0),
                                          child: Text(
                                            statusText,
                                            style: TextStyle(color: statusColor),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                }),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class PieChartPainter extends CustomPainter {
  final int sectionA;
  final int sectionB;
  final double animationValue; // Animation value to control the sweep

  PieChartPainter(this.sectionA, this.sectionB, {required this.animationValue});

  @override
  void paint(Canvas canvas, Size size) {
    Paint paintA = Paint()..color = Colors.green;
    Paint paintB = Paint()..color = Colors.red;

    int total = sectionA + sectionB;
    if (total == 0) return;

    double startAngle = -pi / 2;

    // Animate the sweep angles based on the animation value
    double sweepA = (sectionA / total) * 2 * pi * animationValue;
    double sweepB = (sectionB / total) * 2 * pi * animationValue;

    Rect rect = Rect.fromCenter(
        center: Offset(size.width / 2, size.height / 2),
        width: size.width,
        height: size.height);

    canvas.drawArc(rect, startAngle, sweepA, true, paintA);
    canvas.drawArc(rect, startAngle + sweepA, sweepB, true, paintB);

    // ✅ Draw Percentages
    drawPercentageText(
        canvas, size, startAngle, sweepA, sectionA, total, Colors.white);
    drawPercentageText(canvas, size, startAngle + sweepA, sweepB, sectionB,
        total, Colors.white);
  }

  void drawPercentageText(Canvas canvas, Size size, double startAngle,
      double sweep, int section, int total, Color color) {
    if (section == 0) return;

    double percentage = (section / total) * 100;
    String text = "${percentage.toStringAsFixed(1)}%";

    double middleAngle = startAngle + (sweep / 2);
    double textX = size.width / 2 + cos(middleAngle) * size.width / 4;
    double textY = size.height / 2 + sin(middleAngle) * size.height / 4;

    TextPainter textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style:
            TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();
    textPainter.paint(canvas,
        Offset(textX - textPainter.width / 2, textY - textPainter.height / 2));
  }

  @override
  bool shouldRepaint(PieChartPainter oldDelegate) {
    return oldDelegate.sectionA != sectionA ||
        oldDelegate.sectionB != sectionB ||
        oldDelegate.animationValue != animationValue;
  }
}

class AnimatedPieChart extends StatefulWidget {
  final int sectionA;
  final int sectionB;

  const AnimatedPieChart(
      {super.key, required this.sectionA, required this.sectionB});

  @override
  _AnimatedPieChartState createState() => _AnimatedPieChartState();
}

class _AnimatedPieChartState extends State<AnimatedPieChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(seconds: 1), // Duration of the animation
    );
    _animation = Tween<double>(begin: 0, end: 1).animate(_controller)
      ..addListener(() {
        setState(() {});
      });
    _controller.forward(); // Start the animation
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: PieChartPainter(
        widget.sectionA,
        widget.sectionB,
        animationValue: _animation.value, // Pass the animation value
      ),
    );
  }
}
