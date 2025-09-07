// firebase_options.dart

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return FirebaseOptions(
        apiKey: 'AIzaSyDmYU3vORgisVPhXTfQ4sotg4znXOzqobs',  // Your Firebase API key
        appId: '1:194514942159:android:52af95762ee996cd2d1fba',  // Your Android app ID
        messagingSenderId: '194514942159',  // Your messaging sender ID
        projectId: 'eventify-18035',  // Your Firebase project ID
        storageBucket: 'eventify-18035.appspot.com',  // Your Firebase Storage bucket
        authDomain: 'eventify-18035.firebaseapp.com',  // Your Firebase Auth domain
        databaseURL: 'https://eventify-18035.firebaseio.com',  // Your Firebase Database URL
      );
    } else {
      throw UnsupportedError('This platform is not supported.');
    }
  }
}
