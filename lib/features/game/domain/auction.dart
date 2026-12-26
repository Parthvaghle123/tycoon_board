import 'game_state.dart';

/// Players swapping cities after one of them has landed on AUCTION. That
/// player, the host, trades with one of the others.
class Auction {
  const Auction({
    this.offered = const {},
    this.accepted = const {},
    this.left = const {},
  });

  /// Board indexes of the cities that their owners want to swap, at most one
  /// of each player.
  final Set<int> offered;

  /// Players who accept a swap with the host, as offered now.
  final Set<int> accepted;

  /// Players who have cancelled.
  final Set<int> left;
}

/// What has to happen next for the host and another player to swap.
enum TradeStep {
  /// One of them has not offered anything.
  offer,

  /// The robot would lose value, so it refuses.
  refused,

  /// The other player has to accept.
  accept,

  /// Everything is agreed; one tap makes the swap.
  confirm,
}

/// The rules of an [Auction]. The current player is the host.
extension AuctionRules on GameState {
  bool isInAuction(int playerIndex) =>
      auction != null && !auction!.left.contains(playerIndex);

  /// Whether nobody is left to trade with the host.
  bool get isAuctionOver => auction!.left.length >= players.length - 1;

  List<int> offerOf(int playerIndex) => [
    for (final city in players[playerIndex].cities.keys)
      if (auction!.offered.contains(city)) city,
  ];

  /// What the offered cities have cost, with their upgrades.
  int offerValueOf(int playerIndex) =>
      offerOf(playerIndex)
          .fold(0, (total, city) => total + purchasePriceOf(city));

  /// Offers a city instead of the one its owner has offered before, or takes it
  /// back.
  GameState toggleOffer(int tileIndex) {
    final auction = this.auction!;
    final owner = ownerOf(tileIndex);
    if (owner == null || !isInAuction(owner)) return this;
    return copyWith(
      auction: Auction(
        offered: auction.offered.contains(tileIndex)
            ? auction.offered.difference({tileIndex})
            : {
                ...auction.offered.difference({...offerOf(owner)}),
                tileIndex,
              },
        // Nobody is held to a swap that has changed.
        accepted: owner == currentIndex
            ? const {}
            : auction.accepted.difference({owner}),
        left: auction.left,
      ),
    );
  }

  /// Takes a player out of the auction. Without the host it is over.
  GameState leaveAuction(int playerIndex) {
    final auction = this.auction!;
    final leaving = playerIndex == currentIndex
        ? {
            for (var i = 0; i < players.length; i++)
              if (i != currentIndex) i,
          }
        : {playerIndex};
    return copyWith(
      event: const AuctionCancelled(),
      auction: Auction(
        offered: auction.offered.difference({
          for (final player in leaving) ...players[player].cities.keys,
        }),
        accepted: auction.accepted.difference(leaving),
        left: auction.left.union(leaving),
      ),
    );
  }

  /// How far the host and the player at [partner] are.
  TradeStep tradeStepWith(int partner) {
    if (offerOf(currentIndex).isEmpty || offerOf(partner).isEmpty) {
      return TradeStep.offer;
    }
    // The robot agrees by itself to whatever does not cost it value.
    final hostValue = offerValueOf(currentIndex);
    final partnerValue = offerValueOf(partner);
    if (players[partner].isAi) {
      return hostValue >= partnerValue ? TradeStep.confirm : TradeStep.refused;
    }
    if (currentPlayer.isAi) {
      return partnerValue >= hostValue ? TradeStep.confirm : TradeStep.refused;
    }
    return auction!.accepted.contains(partner)
        ? TradeStep.confirm
        : TradeStep.accept;
  }

  GameState acceptTrade(int partner) {
    if (tradeStepWith(partner) != TradeStep.accept) return this;
    final auction = this.auction!;
    return copyWith(
      auction: Auction(
        offered: auction.offered,
        accepted: {...auction.accepted, partner},
        left: auction.left,
      ),
    );
  }

  /// Swaps the offers of the host and [partner]. Cities keep their upgrades.
  GameState tradeWith(int partner) {
    if (tradeStepWith(partner) != TradeStep.confirm) return this;
    final given = offerOf(currentIndex);
    final received = offerOf(partner);

    GamePlayer swap(int player, List<int> gives, List<int> gets) =>
        players[player].copyWith(
          cities: {
            for (final MapEntry(key: city, value: level)
                in players[player].cities.entries)
              if (!gives.contains(city)) city: level,
            for (final city in gets) city: levelOf(city),
          },
        );

    return copyWith(
      players: [
        for (final (index, player) in players.indexed)
          if (index == currentIndex)
            swap(index, given, received)
          else if (index == partner)
            swap(index, received, given)
          else
            player,
      ],
      event: BoxesTraded(partner),
      auction: Auction(left: auction!.left),
    );
  }
}
