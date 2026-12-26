import 'dart:math';

/// What happens to a player who lands on "?".
sealed class ChanceCard {
  const ChanceCard();

  static const minAmount = 100;
  static const maxAmount = 150;

  /// Draws one of the three kinds with equal chances. [targets] are the tiles
  /// the player can be sent to; without any, the card is about cash.
  factory ChanceCard.draw(Random random, List<int> targets) {
    final amount = minAmount + random.nextInt(maxAmount - minAmount + 1);
    return switch (random.nextInt(targets.isEmpty ? 2 : 3)) {
      0 => CashLost(amount),
      1 => CashWon(amount),
      _ => MoveToTile(targets[random.nextInt(targets.length)]),
    };
  }
}

class CashLost extends ChanceCard {
  const CashLost(this.amount);

  final int amount;
}

class CashWon extends ChanceCard {
  const CashWon(this.amount);

  final int amount;
}

/// Sends the player to a tile they can buy, or pay rent on when another player
/// owns it.
class MoveToTile extends ChanceCard {
  const MoveToTile(this.tileIndex);

  final int tileIndex;
}
