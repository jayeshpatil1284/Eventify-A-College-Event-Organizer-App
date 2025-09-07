import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'add.dart';
import 'package:intl/intl.dart';

class EditEventPage extends StatefulWidget {
  final Map<String, dynamic> event;
  final String? eventId; // Replacing index with eventId

  const EditEventPage({super.key, required this.event, this.eventId});

  @override
  _EditEventPageState createState() => _EditEventPageState();
}

class _EditEventPageState extends State<EditEventPage> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _timeController = TextEditingController();
  final TextEditingController _organizedByController = TextEditingController();
  final TextEditingController _registrationEndDateController =
      TextEditingController();
  final TextEditingController _registrationEndTimeController =
      TextEditingController();

  Set<String> selectedYears = {};
  Set<String> selectedBranches = {};
  String? currentName; // Variable to hold the Current Name of faculty

  final FirebaseAuth _auth = FirebaseAuth.instance;

  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();

    // Fill fields with event data
    _titleController.text = widget.event['title'] ?? '';
    _descriptionController.text = widget.event['description'] ?? '';
    _dateController.text = widget.event['date'] ?? '';
    _locationController.text = widget.event['location'] ?? '';
    _timeController.text = widget.event['time'] ?? '';
    _organizedByController.text = widget.event['organizedBy'] ?? '';
    _registrationEndDateController.text =
        widget.event['registrationEndDate'] ?? '';
    _registrationEndTimeController.text =
        widget.event['registrationEndTime'] ?? '';

    if (widget.event['image'] != null) {
      if (widget.event['image'] is String) {
        // If the image is a file path (local file)
        if (widget.event['image'].startsWith('file://')) {
          _selectedImage = File(
              widget.event['image'].substring(7)); // Remove 'file://' prefix
        } else {
          // If the image is a network URL
          _selectedImage =
              null; // Reset the selectedImage, we will use NetworkImage
        }
      }
    }

    // Pre-select branches if they are available in the event data
    if (widget.event['selected_branches'] != null) {
      List<String> selectedBranchFullNames =
          List<String>.from(widget.event['selected_branches']);

      // Map full names to short names and add to the selectedBranches set
      for (var fullName in selectedBranchFullNames) {
        // Convert full name to short name
        String shortName = _getShortenedBranchName(fullName);
        selectedBranches
            .add(shortName); // Add the short name to selectedBranches
      }
    }

    // Pre-select years if they are available in the event data
    if (widget.event['selected_years'] != null) {
      // Assuming the 'selected_years' field is an array of strings
      Set<String> years = Set<String>.from(widget.event['selected_years']);
      selectedYears
          .addAll(years); // This will add selected years to the selected set
    }
  }

  Future<void> _pickImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      _selectedImage = File(pickedFile.path);
      setState(() {});
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (pickedDate != null) {
      setState(() {
        // Format the picked date to "2024-09-15"
        _registrationEndDateController.text =
            DateFormat('yyyy-MM-dd').format(pickedDate);
      });
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (pickedTime != null) {
      setState(() {
        _registrationEndTimeController.text = pickedTime.format(context);
      });
    }
  }

  // import 'package:firebase_auth/firebase_auth.dart'; // Import for FirebaseAuth

  Future<void> _saveEvent() async {
    try {
      // Validate required fields
      if (_titleController.text.trim().isEmpty) {
        _showError("Please enter the event title.");
        return;
      }
      if (_descriptionController.text.trim().isEmpty) {
        _showError("Please enter the event description.");
        return;
      }
      if (_dateController.text.trim().isEmpty) {
        _showError("Please enter the event date.");
        return;
      }
      if (_locationController.text.trim().isEmpty) {
        _showError("Please enter the event location.");
        return;
      }
      if (_timeController.text.trim().isEmpty) {
        _showError("Please enter the event time.");
        return;
      }
      if (_organizedByController.text.trim().isEmpty) {
        _showError("Please enter who is organizing the event.");
        return;
      }
      if (_registrationEndDateController.text.trim().isEmpty) {
        _showError("Please enter the registration end date.");
        return;
      }
      if (_registrationEndTimeController.text.trim().isEmpty) {
        _showError("Please enter the registration end time.");
        return;
      }
      if (selectedYears.isEmpty) {
        _showError("Please select at least one eligible year.");
        return;
      }
      if (selectedBranches.isEmpty) {
        _showError("Please select at least one eligible branch.");
        return;
      }

      // Keep the existing image URL if no new image is selected
      String? imageUrl = widget.event['image'];

      if (_selectedImage != null) {
        if (!_selectedImage!.path
            .startsWith('https://firebasestorage.googleapis.com/')) {
          imageUrl = await _uploadImageToStorage(_selectedImage!);
        } else {
          imageUrl = _selectedImage!.path;
        }
      }

      User? user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _showError("User not logged in.");
        return;
      }

      String userEmail = user.email ?? "";

      QuerySnapshot facultyQuery = await FirebaseFirestore.instance
          .collection('faculties')
          .where('Email', isEqualTo: userEmail)
          .limit(1)
          .get();

      if (facultyQuery.docs.isEmpty) {
        _showError("No faculty data found for this email.");
        return;
      }

      DocumentSnapshot facultySnapshot = facultyQuery.docs.first;
      String facultyDocId = facultySnapshot.id;
      String? zprn = facultySnapshot['ZPRN'];

      if (zprn == null || zprn.trim().isEmpty) {
        _showError("ZPRN not found for this user.");
        return;
      }

      QuerySnapshot profileQuery = await FirebaseFirestore.instance
          .collection('faculties')
          .doc(facultyDocId)
          .collection('Profile')
          .limit(1)
          .get();

      DocumentSnapshot profileDoc = profileQuery.docs.first;
      var profileData = profileDoc.data() as Map<String, dynamic>;
      currentName = profileData['Name'];

      Map<String, dynamic> eventData = {
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'date': _dateController.text.trim(),
        'location': _locationController.text.trim(),
        'time': _timeController.text.trim(),
        'organizedBy': _organizedByController.text.trim(),
        'registrationEndDate': _registrationEndDateController.text.trim(),
        'registrationEndTime': _registrationEndTimeController.text.trim(),
        'selected_years': selectedYears.toList(),
        'selected_branches': selectedBranches
            .map((branch) => _getFullBranchName(branch))
            .toList(),
        'image': imageUrl,
        'ZPRN': zprn,
        'name': currentName,
      };

      if (widget.eventId == null) {
        await FirebaseFirestore.instance.collection('Events').add(eventData);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Event created successfully!")),
        );
      } else {
        await FirebaseFirestore.instance
            .collection('Events')
            .doc(widget.eventId)
            .update(eventData);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Event updated successfully!")),
        );
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => AddEventApp()),
      );
    } catch (e) {
      print("Error saving/updating event: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to save/update event!")),
      );
    }
  }

// Helper function for showing errors
  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<String> _uploadImageToStorage(File imageFile) async {
    try {
      String fileName = "event_images/${widget.eventId}.jpg";
      Reference storageRef = FirebaseStorage.instance.ref().child(fileName);

      // Upload file to Firebase Storage
      await storageRef.putFile(imageFile);

      // Get the download URL
      String downloadUrl = await storageRef.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      print("Error uploading image: $e");
      rethrow;
    }
  }

  bool isRegistrationClosed() {
    final registrationEndDate =
        "${_registrationEndDateController.text} ${_registrationEndTimeController.text}";
    final registrationEndDateTime = DateTime.tryParse(registrationEndDate);

    if (registrationEndDateTime == null) return false;
    return DateTime.now().isAfter(registrationEndDateTime);
  }

  Widget _buildEventDateTimePicker(
      TextEditingController controller, String label, Function onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextField(
        controller: controller,
        readOnly: true,
        decoration: InputDecoration(
          labelText: label,
          fillColor: Color(0xff5a7ccf),
          prefixIcon: IconButton(
            icon: const Icon(
              Icons.calendar_today,
              color: Color(0xff5a7ccf),
            ),
            onPressed: () => onTap(context),
          ),
          border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(
              Radius.circular(8),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectionButton(String value, Set<String> selectedSet) {
    return KeyedSubtree(
      key: ValueKey(value),
      child: StatefulBuilder(
        builder: (context, setLocalState) {
          final isSelected = selectedSet.contains(value);

          return GestureDetector(
            onTap: () {
              setState(() {
                if (isSelected) {
                  selectedSet.remove(value);
                } else {
                  selectedSet.add(value);
                }
              });
              setLocalState(() {}); // Only rebuild this button
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xff5a7ccf) : Colors.white,
                border: Border.all(
                  color: isSelected ? const Color(0xff5a7ccf) : Colors.black,
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(15),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: const Color(0xff5a7ccf).withOpacity(0.2),
                          spreadRadius: 2,
                          blurRadius: 5,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : [],
              ),
              child: Center(
                child: Text(
                  value,
                  style: TextStyle(
                    color: isSelected ? Colors.black : const Color(0xff5a7ccf),
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  String _getShortenedBranchName(String fullName) {
    final Map<String, String> branchMap = {
      'Computer Engineering': 'Comp',
      'Information Technology': 'IT',
      'Electrical Engineering': 'Elec',
      'Mechanical Engineering': 'Mech',
      'Civil Engineering': 'Civil',
      'Electronics Engineering': 'Entc',
      'Artificial Intelligence & Data Science': 'AI&DS',
      'Artificial Intelligence & Machine Learning': 'AI&ML',
      'Robotics & Automation': 'R&A',
    };

    return branchMap[fullName] ??
        fullName; // Default to the full name if no match
  }

  String _getFullBranchName(String shortenedName) {
    final Map<String, String> branchMap = {
      'Comp': 'Computer Engineering',
      'IT': 'Information Technology',
      'Elec': 'Electrical Engineering',
      'Mech': 'Mechanical Engineering',
      'Civil': 'Civil Engineering',
      'Entc': 'Electronics Engineering',
      'AI&DS': 'Artificial Intelligence & Data Science',
      'AI&ML': 'Artificial Intelligence & Machine Learning',
      'R&A': 'Robotics & Automation',
    };

    return branchMap[shortenedName] ??
        shortenedName; // Default to the shortened name if no match
  }

  @override
  Widget build(BuildContext context) {
    final bool isPortrait =
        MediaQuery.of(context).orientation == Orientation.portrait;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Edit Event"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context, false),
        ),
        backgroundColor: Color(0xff5a7ccf), // Themed AppBar background
        foregroundColor: Colors.black, // Themed title text color
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Image Preview & Selection
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: FutureBuilder<Size>(
                future: _getImageSize(
                    _selectedImage), // Fetch image size asynchronously
                builder: (context, snapshot) {
                  // Set default height
                  double cardHeight = 200.0; // Default height for portrait

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    // Show loading indicator while waiting for the image size
                    return Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    // Handle error
                    return Center(child: Icon(Icons.error, color: Colors.red));
                  }

                  // If the image size is fetched, adjust height based on aspect ratio
                  if (snapshot.hasData) {
                    final width = snapshot.data?.width ?? 0;
                    final height = snapshot.data?.height ?? 0;

                    // Adjust height based on image aspect ratio
                    cardHeight = width > height ? 200.0 : 300.0;
                  }

                  return Container(
                    width: double.infinity,
                    height:
                        cardHeight, // Dynamically adjust height based on aspect ratio
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      image: _selectedImage == null &&
                              widget.event['image'] != null
                          ? DecorationImage(
                              image: NetworkImage(widget.event['image']),
                              fit: BoxFit.cover,
                            )
                          : _selectedImage != null
                              ? DecorationImage(
                                  image: FileImage(_selectedImage!),
                                  fit: BoxFit.cover,
                                )
                              : null,
                    ),
                    child: _selectedImage == null &&
                            (widget.event['image'] == null ||
                                widget.event['image'] == '')
                        ? const Center(
                            child:
                                Icon(Icons.image, size: 50, color: Colors.grey),
                          )
                        : null,
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: _pickImage,
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xff5a7ccf),
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.image),
              label: const Text("Change Image"),
            ),
            const SizedBox(height: 20),

            // Event Fields
            _buildTextField(_titleController, "Event Title", Icons.title),
            _buildTextField(
                _descriptionController, "Event Description", Icons.description),
            _buildEventDateTimePicker(
                _dateController, "Event Date", _selectEventDate),
            _buildEventDateTimePicker(
                _timeController, "Event Time", _selectEventTime),

            _buildTextField(_locationController, "Location", Icons.location_on),
            _buildTextField(
                _organizedByController, "Organized By", Icons.person),

            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text('Select Year', style: TextStyle(fontSize: 18)),
            ),
            SizedBox(
              width:
                  double.infinity, // Ensures the container takes up full width
              child: GridView.builder(
                shrinkWrap:
                    true, // Ensures the GridView takes up only the space it needs
                physics:
                    NeverScrollableScrollPhysics(), // Disables scrolling (optional)
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2, // Adjust this value to fit your design
                  crossAxisSpacing: 5,
                  mainAxisSpacing: 5,
                  childAspectRatio:
                      2, // You can adjust this value to make the grid items taller or shorter
                ),
                itemCount: [
                  'First Year',
                  'Second Year',
                  'Third Year',
                  'Fourth Year'
                ].length,
                itemBuilder: (context, index) {
                  String year = [
                    'First Year',
                    'Second Year',
                    'Third Year',
                    'Fourth Year'
                  ][index];

                  // You can pass a custom style here based on your needs
                  return _buildSelectionButton(year, selectedYears);
                },
              ),
            ),

            // Buttons for selecting Branch
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text('Select Branch', style: TextStyle(fontSize: 18)),
            ),
            SizedBox(
              width:
                  double.infinity, // Ensures the container takes up full width
              child: GridView.builder(
                shrinkWrap:
                    true, // Ensures the GridView takes up only the space it needs
                physics:
                    NeverScrollableScrollPhysics(), // Disables scrolling (optional)
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount:
                      3, // Adjust this value to fit your design (2 or 3 columns)
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 8,
                  childAspectRatio:
                      1.5, // Adjust this to make the grid items taller or shorter
                ),
                itemCount: [
                  'Computer Engineering',
                  'Information Technology',
                  'Electrical Engineering',
                  'Mechanical Engineering',
                  'Civil Engineering',
                  'Electronics Engineering',
                  'Artificial Intelligence & Data Science',
                  'Artificial Intelligence & Machine Learning',
                  'Robotics & Automation'
                ].length,
                itemBuilder: (context, index) {
                  String branch = [
                    'Computer Engineering',
                    'Information Technology',
                    'Electrical Engineering',
                    'Mechanical Engineering',
                    'Civil Engineering',
                    'Electronics Engineering',
                    'Artificial Intelligence & Data Science',
                    'Artificial Intelligence & Machine Learning',
                    'Robotics & Automation'
                  ][index];

                  String shortenedBranch = _getShortenedBranchName(branch);
                  //return _buildSelectionButton(branch, selectedBranches);
                  return _buildSelectionButton(
                      shortenedBranch, selectedBranches);
                },
              ),
            ),

            const SizedBox(height: 20),

            // Registration Deadline Date and Time
            _buildDateTimePicker(_registrationEndDateController,
                "Registration End Date", _selectDate),
            _buildDateTimePicker(_registrationEndTimeController,
                "Registration End Time", _selectTime),

            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: isRegistrationClosed() ? null : _saveEvent,
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xff5a7ccf),
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 50),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text("Save", style: TextStyle(fontSize: 18)),
            ),
            if (isRegistrationClosed())
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text("Registration is closed for this event",
                    style: TextStyle(color: Colors.red)),
              ),
          ],
        ),
      ),
    );
  }

  Future<Size> _getImageSize(File? imageFile) async {
    if (imageFile == null) {
      // If no local image, check if there is a network image URL
      if (widget.event['image'] != null) {
        final networkImage = NetworkImage(widget.event['image']);
        final completer = Completer<Size>();
        final image = Image.network(widget.event['image']);
        image.image.resolve(ImageConfiguration()).addListener(
          ImageStreamListener((ImageInfo info, bool sync) {
            final width = info.image.width.toDouble();
            final height = info.image.height.toDouble();
            completer.complete(
                Size(width, height)); // Complete the future with the image size
          }),
        );
        return completer.future;
      }
      return Size(0, 0); // Return a default size if no image is provided
    }

    // If local image is available, get its size
    final completer = Completer<Size>();
    final image = Image.file(imageFile);
    image.image.resolve(ImageConfiguration()).addListener(
      ImageStreamListener((ImageInfo info, bool sync) {
        final width = info.image.width.toDouble();
        final height = info.image.height.toDouble();
        completer.complete(
            Size(width, height)); // Complete the future with the image size
      }),
    );
    return completer.future;
  }

  Widget _buildTextField(
      TextEditingController controller, String label, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(
            icon,
            color: Color(0xff5a7ccf),
          ),
          border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
        ),
      ),
    );
  }

  Widget _buildDateTimePicker(
      TextEditingController controller, String label, Function onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextField(
        controller: controller,
        readOnly: true,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: IconButton(
            icon: const Icon(
              Icons.calendar_today,
              color: Color(0xff5a7ccf),
            ),
            onPressed: () => onTap(context),
          ),
          border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
        ),
      ),
    );
  }

  Future<void> _selectEventDate(BuildContext context) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (pickedDate != null) {
      setState(() {
        _dateController.text = DateFormat('yyyy-MM-dd').format(pickedDate);
      });
    }
  }

  // Function for selecting Event Time
  Future<void> _selectEventTime(BuildContext context) async {
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (pickedTime != null) {
      setState(() {
        _timeController.text = pickedTime.format(context);
      });
    }
  }
}
