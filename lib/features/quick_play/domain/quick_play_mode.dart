enum QuickPlayMode {
  ai(title: 'Play with AI', description: 'Practice and beat the robot'),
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
  });

  final String title;
  final String description;

  /// Number of human players.
  final int playerCount;
}
