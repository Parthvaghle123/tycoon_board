/// A room could not be created, joined or changed. [message] can be shown to
/// the user.
class RoomFailure implements Exception {
  const RoomFailure(this.message);

  final String message;
}
