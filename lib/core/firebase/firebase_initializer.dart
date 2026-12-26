import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Connects the app to Firebase.
///
/// Android reads its configuration from `android/app/google-services.json`, and
/// iOS from `ios/Runner/GoogleService-Info.plist`. Other platforms are not
/// registered in Firebase yet, so they are skipped.
Future<void> initializeFirebase() async {
  const platforms = [TargetPlatform.android, TargetPlatform.iOS];
  if (kIsWeb || !platforms.contains(defaultTargetPlatform)) return;
  await Firebase.initializeApp();
}
