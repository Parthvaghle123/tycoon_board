import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:tycoon_board/features/auth/data/firebase_auth_repository.dart';
import 'package:tycoon_board/features/auth/data/user_records.dart';
import 'package:tycoon_board/features/auth/domain/auth_failure.dart';

/// Refuses to be deleted.
// ignore: must_be_immutable, the mock itself is not immutable.
class _StubbornUser extends MockUser {
  _StubbornUser() : super(uid: 'a', isAnonymous: true);

  @override
  Future<void> delete() async =>
      throw FirebaseAuthException(code: 'network-request-failed');
}

void main() {
  late FakeFirebaseFirestore firestore;
  setUp(() => firestore = FakeFirebaseFirestore());

  Future<Map<String, dynamic>?> recordOf(String uid) async =>
      (await firestore.collection('users').doc(uid).get()).data();

  FirebaseAuthRepository repositoryFor(MockFirebaseAuth auth) =>
      FirebaseAuthRepository(
        auth,
        GoogleSignIn.instance,
        UserRecords(firestore),
      );

  test('a guest login creates a record', () async {
    final repository = repositoryFor(
      MockFirebaseAuth(
        mockUser: MockUser(uid: 'a', isAnonymous: true, displayName: null),
      ),
    );
    final subscription = repository.authStateChanges().listen((_) {});
    await repository.signInAsGuest();
    await pumpEventQueue();
    await subscription.cancel();

    final record = await recordOf('a');
    expect(record?['uid'], 'a');
    expect(record?['loginMethod'], 'guest');
  });

  for (final (provider, method) in [
    ('google.com', 'google'),
    ('apple.com', 'apple'),
  ]) {
    test('a $method login is saved with name and email', () async {
      final user = MockUser(
        uid: method,
        displayName: 'Asha',
        email: 'asha@example.com',
        photoURL: 'https://example.com/a.png',
        providerData: [
          UserInfo.fromJson({
            'providerId': provider,
            'uid': '1',
            'isAnonymous': false,
            'isEmailVerified': true,
          }),
        ],
        metadata: UserMetadata(1000, 5000),
      );
      // Already signed in when the app starts.
      final repository = repositoryFor(
        MockFirebaseAuth(signedIn: true, mockUser: user),
      );
      await repository.authStateChanges().first;
      await pumpEventQueue();

      final record = await recordOf(method);
      expect(record?['loginMethod'], method);
      expect(record?['name'], 'Asha');
      expect(record?['email'], 'asha@example.com');
      expect(record?['photoUrl'], 'https://example.com/a.png');
      expect((record?['createdAt'] as Timestamp).millisecondsSinceEpoch, 1000);
      expect(
        (record?['lastLoginAt'] as Timestamp).millisecondsSinceEpoch,
        5000,
      );
    });
  }

  test('a later login keeps other fields of the record', () async {
    await firestore.collection('users').doc('a').set({'coins': 5});
    await UserRecords(firestore).save(MockUser(uid: 'a', isAnonymous: true));
    final record = await recordOf('a');
    expect(record?['coins'], 5);
    expect(record?['loginMethod'], 'guest');
  });

  test('deleting the account deletes the record', () async {
    final user = MockUser(uid: 'a', isAnonymous: true);
    await UserRecords(firestore).save(user);
    await repositoryFor(MockFirebaseAuth(signedIn: true, mockUser: user))
        .deleteAccount();
    expect(await recordOf('a'), isNull);
  });

  test('an account that cannot be deleted keeps its record', () async {
    final user = _StubbornUser();
    await UserRecords(firestore).save(user);
    await expectLater(
      repositoryFor(MockFirebaseAuth(signedIn: true, mockUser: user))
          .deleteAccount(),
      throwsA(isA<AuthFailure>()),
    );
    await pumpEventQueue();
    expect(await recordOf('a'), isNotNull);
  });
}
