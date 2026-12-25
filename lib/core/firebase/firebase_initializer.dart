import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Connects the app to Firebase.
///
/// Android reads its configuration from `android/app/google-services.json`.
/// Other platforms are not registered in Firebase yet, so they are skipped.
Future<void> initializeFirebase() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  await Firebase.initializeApp();
}
