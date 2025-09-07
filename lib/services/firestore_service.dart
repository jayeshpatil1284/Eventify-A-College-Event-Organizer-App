import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Function to check if the username exists in the Firestore collections (admins, faculties, students)
  Future<Map<String, String>?> checkUsernameExists(String username) async {
    try {
      // Check in the students collection
      var studentDoc = await _db.collection('students').where('ZPRN', isEqualTo: username).get();
      if (studentDoc.docs.isNotEmpty) {
        return {'collection': 'students', 'uid': studentDoc.docs.first.id}; // Return collection name and document UID
      }

      // Check in the faculties collection
      var facultyDoc = await _db.collection('faculties').where('ZPRN', isEqualTo: username).get();
      if (facultyDoc.docs.isNotEmpty) {
        return {'collection': 'faculties', 'uid': facultyDoc.docs.first.id}; // Return collection name and document UID
      }

      // Check in the admins collection
      var adminDoc = await _db.collection('admins').where('ZPRN', isEqualTo: username).get();
      if (adminDoc.docs.isNotEmpty) {
        return {'collection': 'admins', 'uid': adminDoc.docs.first.id}; // Return collection name and document UID
      }

      return null;  // Username not found in any collection
    } catch (e) {
      print("Error checking username: $e");
      return null;
    }
  }

  // Function to save password to the correct Firestore collection (admins, faculties, students)
  Future<void> savePasswordToUser(String collection, String uid, String password) async {
    try {
      if (collection == 'students') {
        // Save password in the 'students' collection
        await _db.collection('students').doc(uid).update({'password': password});
      } else if (collection == 'faculties') {
        // Save password in the 'faculties' collection
        await _db.collection('faculties').doc(uid).update({'password': password});
      } else if (collection == 'admins') {
        // Save password in the 'admins' collection
        await _db.collection('admins').doc(uid).update({'password': password});
      } else {
        print("Invalid collection: $collection");
      }
    } catch (e) {
      print("Error saving password: $e");
    }
  }
}
