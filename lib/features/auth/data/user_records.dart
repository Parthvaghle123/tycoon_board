import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// The `users/{uid}` document that every account has in Firestore.
class UserRecords {
  const UserRecords(this._firestore);

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _recordOf(User user) =>
      _firestore.collection('users').doc(user.uid);

  /// Creates the record, or brings it up to date.
  ///
  /// Never throws: playing must not depend on it. Without internet, Firestore
  /// keeps the record on the phone and sends it later.
  Future<void> save(User user) async {
    try {
      await _recordOf(user).set({
        'uid': user.uid,
        'loginMethod': _loginMethodOf(user),
        'name': user.displayName,
        'email': user.email,
        'photoUrl': user.photoURL,
        'createdAt': user.metadata.creationTime,
        'lastLoginAt': user.metadata.lastSignInTime,
      }, SetOptions(merge: true));
    } on FirebaseException catch (e) {
      debugPrint('Saving the user record failed: $e');
    }
  }

  /// A transaction, because it fails without internet instead of deleting the
  /// record at some later time.
  Future<void> delete(User user) => _firestore.runTransaction(
    (transaction) async => transaction.delete(_recordOf(user)),
    timeout: const Duration(seconds: 10),
  );

  static String _loginMethodOf(User user) {
    if (user.isAnonymous) return 'guest';
    final providers = user.providerData.map((info) => info.providerId);
    return providers.contains('apple.com') ? 'apple' : 'google';
  }
}
