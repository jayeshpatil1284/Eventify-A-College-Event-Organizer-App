/*import 'package:eventify/pages/faculty/completed_list.dart';
import 'package:flutter/material.dart';

import 'BottomNavigation.dart';
import 'add.dart';
import 'explorePage.dart';
import 'profile_page.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

void main() {
  runApp(const Live());
}

const bgColor = Color(0xfffafafa);

class Live extends StatefulWidget {
  const Live({super.key});

  @override
  State<Live> createState() => _LiveState();
}

class _LiveState extends State<Live> {
  bool isScanCompleted = false;
  bool isflashOn = false;
  bool isFrontCamera = false;
  MobileScannerController controller = MobileScannerController();

  void scanScreen() {
    isScanCompleted = true;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      //debugShowCheckedModeBanner: false,
      onWillPop: () async {
        // Navigate to the ExplorePage instead of closing the app
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => ExplorePage()),
        );
        return true; // Prevent the default back button action
      },
      child: Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(
          actions: [
            IconButton(
                onPressed: () {
                  setState(() {
                    isflashOn = !isflashOn;
                  });
                  controller.toggleTorch();
                },
                icon: Icon(Icons.flash_on,
                    color: isflashOn ? Colors.black : Colors.white)),
            IconButton(
                onPressed: () {
                  setState(() {
                    isFrontCamera = !isFrontCamera;
                  });
                  controller.switchCamera();
                },
                icon: Icon(Icons.camera_front,
                    color: isFrontCamera ? Colors.black : Colors.white)),
          ],
          centerTitle: true,
          title: const Text("Scanner"),
          automaticallyImplyLeading: false,
          backgroundColor: Colors.blue,
        ),
        body: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Expanded(
                child: Column(
                  children: [
                    Text("Place the Qr in the Area."),
                    Text("Scanning will be started Automatically."),
                  ],
                ),
              ),
              Expanded(
                flex: 4,
                child: Center(
                  child: Stack(alignment: Alignment.center, children: [
                    Container(
                      width: 220, // Set the width of the outer container
                      height: 220, // Set the height of the outer container
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.blue,
                            Colors.purple,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        // borderRadius:
                        //     BorderRadius.circular(20), // Rounded corners
                      ),
                    ),
                    SizedBox(
                      width: 210,
                      height: 210,
                      child: MobileScanner(
                        controller: controller,
                        onDetect: (barcode) {
                          if (!isScanCompleted) {
                            // String code = barcode.rawValue ?? '---';
                            isScanCompleted = false;
                          }
                        },
                      ),
                    ),
                  ]),
                ),
              ),
              const Spacer(),
              const Expanded(
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.copyright, size: 17),
                      Text(
                        " Eventify",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: CustomBottomNavigationBar(
          currentIndex: 1,
          onTap: (index) {
            setState(() {
              // _selectedIndex = index;
            });
            switch (index) {
              case 0:
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => ExplorePage()),
                );
                break;
              case 1:
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => Live()),
                );
                break;
              case 2:
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => AddEventApp()),
                );
                break;
              case 3:
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => CompletedList()),
                );
                break;
              case 4:
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => ProfilePage()),
                );
                break;
            }
          },
          // username: widget.username,
        ),
      ),
    );
  }
}*/
//qr_scanner.dart


import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'explorePage.dart';

const bgColor = Color(0xfffafafa);

class Live extends StatefulWidget {
  const Live({super.key});

  @override
  State<Live> createState() => _LiveState();
}

class _LiveState extends State<Live> {
  bool isScanCompleted = false;
  bool isflashOn = false;
  bool isFrontCamera = false;
  MobileScannerController controller = MobileScannerController();

  final int _selectedIndex = 1; // 🔧 Added index for bottom navigation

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

  @override
  Widget build(BuildContext context) {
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
          actions: [
            IconButton(
              onPressed: () {
                setState(() {
                  isflashOn = !isflashOn;
                });
                controller.toggleTorch();
              },
              icon: Icon(Icons.flash_on,
                  color: isflashOn ? Colors.black : Colors.white),
            ),
            IconButton(
              onPressed: () {
                setState(() {
                  isFrontCamera = !isFrontCamera;
                });
                controller.switchCamera();
              },
              icon: Icon(Icons.camera_front,
                  color: isFrontCamera ? Colors.black : Colors.white),
            ),
          ],
          centerTitle: true,
          title: const Text("Scanner"),
          automaticallyImplyLeading: false,
          backgroundColor: Color(0xff5a7ccf), // Themed AppBar background
          foregroundColor: Colors.black,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => ExplorePage()),
            ),
            color: Colors.black, // Themed icon color
          ),
        ),
        body: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Expanded(
                child: Column(
                  children: [
                    Text("Place the Qr in the Area."),
                    Text("Scanning will be started Automatically."),
                  ],
                ),
              ),
              Expanded(
                flex: 4,
                child: Center(
                  child: Stack(alignment: Alignment.center, children: [
                    Container(
                      width: 220,
                      height: 220,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.blue, Colors.purple],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 210,
                      height: 210,
                      child: MobileScanner(
                        controller: controller,
                        onDetect: (barcode) async {
                          if (!isScanCompleted && barcode.barcodes.isNotEmpty) {
                            final code = barcode.barcodes.first.rawValue;
                            if (code != null) {
                              isScanCompleted = true;
                              await _processQRCode(code);
                            }
                          }
                        },
                      ),
                    ),
                  ]),
                ),
              ),
              const Spacer(),
              const Expanded(
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.copyright, size: 17),
                      Text(
                        " Eventify",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        // bottomNavigationBar: NavigationBar(
        //   selectedIndex: _selectedIndex,
        //   onDestinationSelected: (int index) {
        //     setState(() {
        //       _selectedIndex = index;
        //     });
        //     _onItemTapped(index);
        //   },
        //   destinations: const [
        //     NavigationDestination(
        //       icon: Icon(Icons.home_outlined),
        //       selectedIcon: Icon(Icons.home),
        //       label: 'Home',
        //     ),
        //     NavigationDestination(
        //       icon: Icon(Icons.qr_code_scanner_outlined),
        //       selectedIcon: Icon(Icons.qr_code_scanner),
        //       label: 'QR Scanner',
        //     ),
        //     NavigationDestination(
        //       icon: Icon(Icons.event_note_outlined),
        //       selectedIcon: Icon(Icons.event_note),
        //       label: 'Add Event',
        //     ),
        //     NavigationDestination(
        //       icon: Icon(Icons.history), // More appropriate for "Past Events"
        //       selectedIcon: Icon(Icons.history_edu),
        //       label: 'Past Events',
        //     ),
        //     NavigationDestination(
        //       icon: Icon(Icons.person_outline),
        //       selectedIcon: Icon(Icons.person),
        //       label: 'Profile',
        //     ),
        //   ],
        //   height: 70,
        //   indicatorColor: Color(0xffb1c8f2),
        //   backgroundColor: Theme.of(context).colorScheme.surface,
        //   labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        // ),


      ),
    );
  }

  Future<void> _processQRCode(String qrData) async {
    try {
      RegExp eventIdRegex = RegExp(r"Event ID:\s*(\w+)");
      RegExp zprnRegex = RegExp(r"ZPRN:\s*(\w+)");

      final eventIdMatch = eventIdRegex.firstMatch(qrData);
      final zprnMatch = zprnRegex.firstMatch(qrData);

      if (eventIdMatch != null && zprnMatch != null) {
        String eventId = eventIdMatch.group(1)!;
        String zprn = zprnMatch.group(1)!;

        DocumentReference studentDocRef = FirebaseFirestore.instance
            .collection("Event Registration")
            .doc(eventId)
            .collection("Student Registration")
            .doc(zprn);

        DocumentSnapshot studentDoc = await studentDocRef.get();

        if (studentDoc.exists) {
          _showConfirmationDialog(studentDocRef, zprn);
        } else {
          _showErrorDialog(
              "Student with ZPRN $zprn not found in event $eventId");
        }
      } else {
        _showErrorDialog(
            "Invalid QR format. Make sure it contains Event ID and ZPRN.");
      }
    } catch (e) {
      _showErrorDialog("An error occurred while scanning: $e");
    }
  }

  void _showConfirmationDialog(DocumentReference studentDocRef, String zprn) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Confirm Attendance"),
          content: Text("Mark attendance as 'Present' for ZPRN: $zprn?"),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _restartScanner();
              },
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () async {
                await studentDocRef.update({"attendance": "Present"});
                Navigator.pop(context);
                _showSuccessDialog("Attendance marked as Present for $zprn");
              },
              child: const Text("Confirm"),
            ),
          ],
        );
      },
    );
  }

  void _showSuccessDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text("Success ✅"),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _restartScanner();
              },
              child: const Text("OK"),
            ),
          ],
        );
      },
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text("Invalid QR ❌"),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _restartScanner();
              },
              child: const Text("OK"),
            ),
          ],
        );
      },
    );
  }

  void _restartScanner() {
    setState(() {
      isScanCompleted = false;
    });
  }
}