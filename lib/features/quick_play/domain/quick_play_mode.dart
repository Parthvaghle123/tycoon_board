import 'package:flutter/foundation.dart';

enum QuickPlayMode {
  ai(title: 'Play with AI', description: 'Practice and beat the robot'),

  /// Solo board for trying things out. Only offered in debug builds.
  onePlayer(
    title: '1 Player',
    description: r'Debug: start with $200,000',
    startingCash: 200000,
  ),
  twoPlayers(
    title: '2 Players',
    description: 'One-on-one duel',
    playerCount: 2,
  ),
  threePlayers(
    title: '3 Players',
    description: 'Three-way race',
    playerCount: 3,
  ),
  fourPlayers(
    title: '4 Players',
    description: 'Full board fun',
    playerCount: 4,
  );

  const QuickPlayMode({
    required this.title,
    required this.description,
    this.playerCount = 1,
    this.startingCash = 1000,
  });

  final String title;
  final String description;

  /// Number of human players.
  final int playerCount;

  /// Cash every player has at the start of a game.
  final int startingCash;

  /// Modes to choose from in this build.
  static List<QuickPlayMode> get available => [
    for (final mode in values)
      if (kDebugMode || mode != onePlayer) mode,
  ];
}
