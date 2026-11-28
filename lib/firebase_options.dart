import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static const String projectId = 'shoply-ee347';
  static const String emulatorProjectId = 'demo-shoply';

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'Shoply Firebase configuration is currently set up for Android and iOS.',
      );
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'Shoply Firebase configuration is not available for this platform.',
        );
    }
  }

  static FirebaseOptions get emulator =>
      currentPlatform.copyWith(projectId: emulatorProjectId);

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBzHBPXV0WxYX48Y6uaX9IbdilJcbRaqpk',
    appId: '1:271541354934:android:04d98f0c5d27347a500117',
    messagingSenderId: '271541354934',
    projectId: projectId,
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCr6CssNzGauF0ipwcDrKrnIJyV01YjbLg',
    appId: '1:271541354934:ios:f12ae32051d7c53c500117',
    messagingSenderId: '271541354934',
    projectId: projectId,
    iosBundleId: 'com.example.shoply',
  );
}
