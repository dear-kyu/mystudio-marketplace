// File generated manually from Firebase Console Android & Web configs.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBirwaXJXHX-891BA7Du99Dx6OGDO_3qgU',
    appId: '1:431978680651:web:e207bc550ad58c882398ce',
    messagingSenderId: '431978680651',
    projectId: 'mystudio-a31c2',
    authDomain: 'mystudio-a31c2.firebaseapp.com',
    storageBucket: 'mystudio-a31c2.firebasestorage.app',
    measurementId: 'G-FXMTN2H6YL',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCynSds9tIYIBdwiEeFk3Xr4ULpxzE9Ul4',
    appId: '1:431978680651:android:65785109c56ef7492398ce',
    messagingSenderId: '431978680651',
    projectId: 'mystudio-a31c2',
    storageBucket: 'mystudio-a31c2.firebasestorage.app',
  );
}
