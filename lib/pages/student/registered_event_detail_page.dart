import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'my_events_page.dart';
import 'dart:math';
import 'package:qr_flutter/qr_flutter.dart';

class RegisteredEventDetailPage extends StatefulWidget {
  final Event event;

  RegisteredEventDetailPage({required this.event});

  @override
  _RegisteredEventDetailPageState createState() =>
      _RegisteredEventDetailPageState();
}

class _RegisteredEventDetailPageState extends State<RegisteredEventDetailPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String formattedEventDate =
    DateFormat('dd-MM-yyyy').format(widget.event.date);
    String eventTime = DateFormat('hh:mm a').format(widget.event.date);
    String studentName = widget.event.studentName;
    String studentZPRN = widget.event.studentZPRN;
    String eventId = widget.event.eventId;
    String location = widget.event.eventLocation;
    String qrData = 'Event ID: $eventId\nZPRN: $studentZPRN';

    return Scaffold(
      appBar: AppBar(
        title: const Text("Registered Event"),
        titleSpacing: 0,
        backgroundColor: const Color(0xff5a7ccf),
      ),
      body: Container(
        color: Colors.white,
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: 16.0, bottom: 30.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  "Event Pass",
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w500,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 12),
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return Container(
                      width: MediaQuery.of(context).size.width * 0.87,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: const [
                            Color(0xff5a7ccf),
                            Color(0xffaaaaaa),
                          ],
                          begin: Alignment(-1 + 2 * _controller.value, -1),
                          end: Alignment(1 - 2 * _controller.value, 1),
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(color: Colors.black26, blurRadius: 5)
                        ],
                      ),
                      child: child,
                    );
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 20),
                      Text(
                        widget.event.name,
                        style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(10),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            QrImageView(
                              data: qrData,
                              version: QrVersions.auto,
                              size: 240.0,
                            ),
                            Positioned(
                              top: 0,
                              left: 0,
                              child: Container(
                                width: 30,
                                height: 30,
                                decoration: const BoxDecoration(
                                  border: Border(
                                    top: BorderSide(color: Colors.black, width: 4),
                                    left: BorderSide(color: Colors.black, width: 4),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 0,
                              right: 0,
                              child: Container(
                                width: 30,
                                height: 30,
                                decoration: const BoxDecoration(
                                  border: Border(
                                    top: BorderSide(color: Colors.black, width: 4),
                                    right: BorderSide(color: Colors.black, width: 4),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              left: 0,
                              child: Container(
                                width: 30,
                                height: 30,
                                decoration: const BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(color: Colors.black, width: 4),
                                    left: BorderSide(color: Colors.black, width: 4),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                width: 30,
                                height: 30,
                                decoration: const BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(color: Colors.black, width: 4),
                                    right: BorderSide(color: Colors.black, width: 4),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.black, width: 2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          "SCAN ME",
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: CustomPaint(
                              size: const Size(double.infinity, 20),
                              painter: DottedLinePainter(),
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                                  decoration: BoxDecoration(
                                    border: Border.all(color: Colors.black, width: 2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Text(
                                    "ADMIT ONE",
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Name',
                                style: TextStyle(fontSize: 20, color: Colors.black54),
                              ),
                              Text(
                                studentName,
                                style: const TextStyle(
                                  fontSize: 20,
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  // Date Column - left aligned
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Date',
                                        style: TextStyle(fontSize: 20, color: Colors.black54),
                                      ),
                                      Text(
                                        formattedEventDate,
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Expanded(child: Container()), // Spacer
                                  // Time Column with different paddings
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(right: 44.0), // padding for "Time" label
                                        child: const Text(
                                          'Time',
                                          style: TextStyle(fontSize: 20, color: Colors.black54),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.only(right: 1.0), // different padding for dynamic time
                                        child: Text(
                                          eventTime,
                                          style: const TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),

                              const SizedBox(height: 5),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  // Date Column - left aligned
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'ZPRN',
                                        style: TextStyle(fontSize: 20, color: Colors.black54),
                                      ),
                                      Text(
                                        studentZPRN,
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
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

class DottedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 1;

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    double startX = 0;
    final y = size.height / 2;

    while (startX < size.width) {
      canvas.drawLine(Offset(startX, y), Offset(startX + dashWidth, y), paint);
      startX += dashWidth + dashSpace;
    }

    final notchRadius = 10.0;
    final notchCenterLeft = Offset(0, y);
    final notchPathLeft =
    Path()..addOval(Rect.fromCircle(center: notchCenterLeft, radius: notchRadius));

    paint.color = Colors.white;
    paint.style = PaintingStyle.fill;
    canvas.drawPath(notchPathLeft, paint);

    final notchCenterRight = Offset(size.width, y);
    final notchPathRight =
    Path()..addOval(Rect.fromCircle(center: notchCenterRight, radius: notchRadius));
    canvas.drawPath(notchPathRight, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
