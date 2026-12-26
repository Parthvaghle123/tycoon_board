import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/firestore_room_repository.dart';
import '../../domain/room.dart';
import '../../domain/room_repository.dart';

final roomRepositoryProvider = Provider<RoomRepository>(
  (ref) => FirestoreRoomRepository(FirebaseFirestore.instance),
);

/// The room with the given code, or null once it is closed.
final roomProvider = StreamProvider.autoDispose.family<Room?, String>(
  (ref, code) => ref.watch(roomRepositoryProvider).watch(code),
);
