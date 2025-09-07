import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class ListPage extends StatefulWidget {
  final String data; // 'faculties' or 'students'

  const ListPage(this.data, {super.key});

  @override
  State<ListPage> createState() => _ListPageState();
}

class _ListPageState extends State<ListPage> {
  List<Map<String, dynamic>> list = [];
  bool isLoading = true;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Define your theme colors here for easy access
  final Color primaryBlue = const Color(0xff5a7ccf);
  final Color darkBlue = const Color(0xff4663b8);
  final Color lightBlue = const Color(0xff8a9eef);
  final Color pastelBlue = const Color(0xffa1b8ff);
  final Color accentPurple = const Color(0xff7a68d9);
  final Color veryLightBlue = const Color(0xffdbe4ff);

  @override
  void initState() {
    super.initState();
    if (widget.data == "faculty") {
      _fetchFacultyData();
    } else if (widget.data == "student") {
      _fetchStudentData();
    }
  }

  // void _showAddDialog() {
  //   String email = '';
  //   String zprn = '';

  //   showDialog(
  //     context: context,
  //     builder: (context) {
  //       return Dialog(
  //         shape: RoundedRectangleBorder(
  //           borderRadius: BorderRadius.circular(16),
  //         ),
  //         elevation: 8,
  //         backgroundColor: Colors.white,
  //         child: Padding(
  //           padding: const EdgeInsets.all(20.0),
  //           child: Column(
  //             mainAxisSize: MainAxisSize.min,
  //             children: [
  //               Text(
  //                 'Add ${widget.data}',
  //                 style: TextStyle(
  //                   fontSize: 22,
  //                   fontWeight: FontWeight.bold,
  //                   color: darkBlue, // Theme color for dialog title
  //                 ),
  //               ),
  //               SizedBox(height: 20),
  //               TextField(
  //                 decoration: InputDecoration(
  //                   labelText: 'Email',
  //                   labelStyle:
  //                       TextStyle(color: primaryBlue), // Theme color for label
  //                   focusedBorder: OutlineInputBorder(
  //                     borderSide: BorderSide(
  //                         color: primaryBlue,
  //                         width: 2), // Themed focused border
  //                     borderRadius: BorderRadius.circular(12),
  //                   ),
  //                   enabledBorder: OutlineInputBorder(
  //                     borderSide: BorderSide(
  //                         color: primaryBlue
  //                             .withOpacity(0.5)), // Themed enabled border
  //                     borderRadius: BorderRadius.circular(12),
  //                   ),
  //                   contentPadding:
  //                       EdgeInsets.symmetric(vertical: 10, horizontal: 15),
  //                 ),
  //                 onChanged: (value) {
  //                   email = value;
  //                 },
  //               ),
  //               SizedBox(height: 15),
  //               TextField(
  //                 decoration: InputDecoration(
  //                   labelText: 'ZPRN',
  //                   labelStyle:
  //                       TextStyle(color: primaryBlue), // Theme color for label
  //                   focusedBorder: OutlineInputBorder(
  //                     borderSide: BorderSide(
  //                         color: primaryBlue,
  //                         width: 2), // Themed focused border
  //                     borderRadius: BorderRadius.circular(12),
  //                   ),
  //                   enabledBorder: OutlineInputBorder(
  //                     borderSide: BorderSide(
  //                         color: primaryBlue
  //                             .withOpacity(0.5)), // Themed enabled border
  //                     borderRadius: BorderRadius.circular(12),
  //                   ),
  //                   contentPadding:
  //                       EdgeInsets.symmetric(vertical: 10, horizontal: 15),
  //                 ),
  //                 onChanged: (value) {
  //                   zprn = value;
  //                 },
  //               ),
  //               SizedBox(height: 20),
  //               Row(
  //                 mainAxisAlignment: MainAxisAlignment.end,
  //                 children: [
  //                   TextButton(
  //                     style: TextButton.styleFrom(
  //                       foregroundColor:
  //                           primaryBlue, // Theme color for text button
  //                     ),
  //                     child: const Text(
  //                       'Cancel',
  //                       style: TextStyle(fontSize: 16),
  //                     ),
  //                     onPressed: () => Navigator.pop(context),
  //                   ),
  //                   const SizedBox(width: 8), // Add some spacing
  //                   ElevatedButton(
  //                     style: ElevatedButton.styleFrom(
  //                       backgroundColor:
  //                           darkBlue, // Theme color for elevated button
  //                       foregroundColor:
  //                           Colors.white, // Text color for contrast
  //                       shape: RoundedRectangleBorder(
  //                         borderRadius: BorderRadius.circular(12),
  //                       ),
  //                     ),
  //                     child: const Text(
  //                       'Add',
  //                       style: TextStyle(fontSize: 16),
  //                     ),
  //                     onPressed: () {
  //                       if (email.isNotEmpty && zprn.isNotEmpty) {
  //                         _addEntry(email, zprn);
  //                         Navigator.pop(context);
  //                       }
  //                     },
  //                   ),
  //                 ],
  //               ),
  //             ],
  //           ),
  //         ),
  //       );
  //     },
  //   );
  // }

  void _showAddDialog() {
    String email = '';
    String zprn = '';
    String emailError = '';
    String zprnError = '';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 8,
              backgroundColor: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Add ${widget.data}',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: darkBlue,
                      ),
                    ),
                    SizedBox(height: 20),
                    TextField(
                      decoration: InputDecoration(
                        labelText: 'Email',
                        labelStyle: TextStyle(color: primaryBlue),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: primaryBlue, width: 2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderSide:
                              BorderSide(color: primaryBlue.withOpacity(0.5)),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding:
                            EdgeInsets.symmetric(vertical: 10, horizontal: 15),
                        errorText: emailError.isNotEmpty ? emailError : null,
                      ),
                      onChanged: (value) {
                        setState(() {
                          email = value;
                          emailError = '';
                        });
                      },
                    ),
                    SizedBox(height: 15),
                    TextField(
                      decoration: InputDecoration(
                        labelText: 'ZPRN',
                        labelStyle: TextStyle(color: primaryBlue),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: primaryBlue, width: 2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderSide:
                              BorderSide(color: primaryBlue.withOpacity(0.5)),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding:
                            EdgeInsets.symmetric(vertical: 10, horizontal: 15),
                        errorText: zprnError.isNotEmpty ? zprnError : null,
                      ),
                      onChanged: (value) {
                        setState(() {
                          zprn = value;
                          zprnError = '';
                        });
                      },
                    ),
                    SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: primaryBlue,
                          ),
                          child: const Text('Cancel',
                              style: TextStyle(fontSize: 16)),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: darkBlue,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child:
                              const Text('Add', style: TextStyle(fontSize: 16)),
                          onPressed: () {
                            setState(() {
                              emailError =
                                  email.isEmpty ? 'Email is required' : '';
                              zprnError =
                                  zprn.isEmpty ? 'ZPRN is required' : '';
                            });

                            if (email.isNotEmpty && zprn.isNotEmpty) {
                              _addEntry(email, zprn);
                              Navigator.pop(context);
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _fetchFacultyData() async {
    try {
      QuerySnapshot querySnapshot =
          await _firestore.collection('faculties').get();
      setState(() {
        list = querySnapshot.docs.map((doc) {
          return {
            'Email': doc['Email'],
            'ZPRN': doc['ZPRN'],
            'id': doc.id,
          };
        }).toList();
        isLoading = false;
      });
    } catch (e) {
      print("Error fetching faculty data: $e");
    }
  }

  Future<void> _fetchStudentData() async {
    try {
      QuerySnapshot querySnapshot =
          await _firestore.collection('students').get();
      setState(() {
        list = querySnapshot.docs.map((doc) {
          return {
            'Email': doc['Email'],
            'ZPRN': doc['ZPRN'],
            'id': doc.id,
          };
        }).toList();
        isLoading = false;
      });
    } catch (e) {
      print("Error fetching student data: $e");
    }
  }

  Future<void> _addEntry(String email, String zprn) async {
    try {
      await _firestore
          .collection(widget.data == 'faculty' ? 'faculties' : 'students')
          .doc(zprn)
          .set({
        'Email': email,
        'ZPRN': zprn,
        'Password': '',
      });
      setState(() {
        isLoading = true;
      });
      widget.data == 'faculty' ? _fetchFacultyData() : _fetchStudentData();
    } catch (e) {
      print("Error adding ${widget.data}: $e");
    }
  }

  Future<void> _removeEntry(String id) async {
    try {
      await _firestore
          .collection(widget.data == 'faculty' ? 'faculties' : 'students')
          .doc(id)
          .delete();
      setState(() {
        isLoading = true;
      });
      widget.data == 'faculty' ? _fetchFacultyData() : _fetchStudentData();
    } catch (e) {
      print("Error removing ${widget.data}: $e");
    }
  }

  Future<void> _editEntry(String id, String newEmail, String newZprn) async {
    print('Editing ID: $id, Email: $newEmail, ZPRN: $newZprn');

    try {
      await _firestore
          .collection(widget.data == 'faculty' ? 'faculties' : 'students')
          .doc(id)
          .update({
        'Email': newEmail,
        'ZPRN': newZprn,
      });

      print('Update successful');

      setState(() {
        isLoading = true;
      });

      widget.data == 'faculty' ? _fetchFacultyData() : _fetchStudentData();
    } catch (e) {
      print("Error editing ${widget.data}: $e");
    }
  }

  void _showEditDialog(String id, String currentEmail, String currentZprn) {
    final emailController = TextEditingController(text: currentEmail);
    final zprnController = TextEditingController(text: currentZprn);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Edit Entry',
            style: TextStyle(
              color: darkBlue, // Themed dialog title
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailController,
                decoration: InputDecoration(
                  labelText: 'Email',
                  labelStyle: TextStyle(color: primaryBlue),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: primaryBlue, width: 2),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: primaryBlue.withOpacity(0.5)),
                  ),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: zprnController,
                decoration: InputDecoration(
                  labelText: 'ZPRN',
                  labelStyle: TextStyle(color: primaryBlue),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: primaryBlue, width: 2),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: primaryBlue.withOpacity(0.5)),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: primaryBlue,
              ),
              child: const Text('Cancel'),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: darkBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Save'),
              onPressed: () {
                Navigator.of(context).pop();
                _showConfirmationDialog(
                  id,
                  emailController.text.trim(),
                  zprnController.text.trim(),
                  'edit',
                );
              },
            ),
          ],
        );
      },
    );
  }

  void _showConfirmationDialog(
      String id, String newEmail, String newZprn, String action) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Are you sure?',
            style: TextStyle(
              color: darkBlue, // Themed dialog title
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(action == 'edit'
              ? 'Do you want to save the changes?'
              : 'Do you want to delete this entry?'),
          actions: <Widget>[
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: primaryBlue,
              ),
              child: const Text('Cancel'),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: action == 'edit'
                    ? darkBlue
                    : Colors.red, // Themed based on action
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Yes'),
              onPressed: () {
                Navigator.of(context).pop();
                if (action == 'edit') {
                  _editEntry(id, newEmail, newZprn);
                } else {
                  _removeEntry(id);
                }
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildShimmerList() {
    return Expanded(
      child: ListView.builder(
        itemCount: 6,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 18,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 16,
                      width: 200,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildListView() {
    return Expanded(
      child: list.isEmpty
          ? Center(
              child: Text(
                "No ${widget.data} found.",
                style:
                    TextStyle(fontSize: 16, color: primaryBlue), // Themed text
              ),
            )
          : ListView.builder(
              itemCount: list.length,
              itemBuilder: (context, index) {
                final item = list[index];
                return Dismissible(
                  key: Key(item['id']),
                  direction: DismissDirection.horizontal,
                  confirmDismiss: (direction) async {
                    if (direction == DismissDirection.startToEnd) {
                      _showEditDialog(item['id'], item['Email'], item['ZPRN']);
                      return false; // Prevent actual dismissal
                    } else if (direction == DismissDirection.endToStart) {
                      _showConfirmationDialog(
                          item['id'], item['Email'], item['ZPRN'], 'delete');
                      return false;
                    }
                    return false;
                  },
                  background: Container(
                    decoration: BoxDecoration(
                      color: lightBlue, // Themed edit swipe background
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.centerLeft, // Explicit alignment
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: const Icon(Icons.edit, color: Colors.white),
                  ),
                  secondaryBackground: Container(
                    decoration: BoxDecoration(
                      color: Colors
                          .red, // Keep red for delete for common recognition
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  child: Container(
                      width: double.infinity,
                      margin: const EdgeInsets.symmetric(
                          horizontal: 0,
                          vertical: 8), // Adjusted for better visual flow
                      decoration: BoxDecoration(
                        color:
                            veryLightBlue, // Use a very light theme color for card background
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: primaryBlue
                                .withOpacity(0.1), // Themed shadow color
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text.rich(
                              // Use Text.rich for mixed styles
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'Email : ', // Static text
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color:
                                          Colors.black, // Static part is black
                                    ),
                                  ),
                                  TextSpan(
                                    text:
                                        item['Email'] ?? 'N/A', // Dynamic data
                                    style: TextStyle(
                                      fontSize: 18,
                                      
                                      color: Colors
                                          .black87, // Data part is black87
                                    ),
                                  ),
                                ],
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                            const SizedBox(height: 12),
                            Text.rich(
                              // Use Text.rich for mixed styles
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'ZPRN : ', // Static text
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color:
                                          Colors.black, // Static part is black
                                    ),
                                  ),
                                  TextSpan(
                                    text: item['ZPRN'] ?? 'N/A', // Dynamic data
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors
                                          .black87, // Data part is black87
                                    ),
                                  ),
                                ],
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ],
                        ),
                      )),
                );
              },
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.data[0].toUpperCase() + widget.data.substring(1);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '$title List',
          style:
              const TextStyle(color: Colors.white), // AppBar title text color
        ),
        backgroundColor: darkBlue, // Themed AppBar background
        elevation: 6,
        iconTheme:
            const IconThemeData(color: Colors.white), // Back button color
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const SizedBox(height: 20),
            isLoading ? _buildShimmerList() : _buildListView(),
          ],
        ),
        //isLoading
        //     ? Center(
        //         child: CircularProgressIndicator(
        //         color: primaryBlue, // Themed loading indicator
        //       ))
        //     : Column(
        //         children: [
        //           const SizedBox(
        //               height: 20), // Reduced space at top for better alignment
        //           _buildListView(),
        //         ],
        //       ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        backgroundColor: accentPurple, // Themed Floating Action Button
        tooltip: 'Add ${widget.data}',
        child: const Icon(Icons.add, color: Colors.white), // Icon color
      ),
    );
  }
}
