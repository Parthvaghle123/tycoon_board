import 'game_state.dart';

/// Players swapping cities after one of them, the host, has landed on AUCTION.
///
/// They act one after another, each only for themselves: the host puts up a
/// city, every other player offers one of theirs for it or cancels, and then
/// the host trades with one of them.
class Auction {
  const Auction({
    required this.activeIndex,
    this.offers = const {},
    this.left = const {},
  });

  /// The only player who can do something now.
  final int activeIndex;

  /// Board index of the city that each player has put up.
  final Map<int, int> offers;

  /// Players who have cancelled, or had nothing to offer.
  final Set<int> left;
}

/// The rules of an [Auction]. The current player is the host.
extension AuctionRules on GameState {
  GameState openAuction() => copyWith(
    auction: Auction(
      activeIndex: currentIndex,
      left: {
        for (final (index, player) in players.indexed)
          if (index != currentIndex && player.cities.isEmpty) index,
      },
    ),
    secondsLeft: GameState.turnSeconds,
  );

  GamePlayer get auctionPlayer => players[auction!.activeIndex];

  bool get isHostActive => auction!.activeIndex == currentIndex;

  /// Whether everyone has answered, so that the host can trade.
  bool get isHostChoosing =>
      isHostActive && auction!.offers.containsKey(currentIndex);

  /// Whether nobody is left to trade with the host.
  bool get isAuctionOver => auction!.left.length >= players.length - 1;

  /// Puts up a city of the active player; those of others are refused. Then
  /// it is the next player's turn.
  GameState offerItem(int tileIndex) {
    final auction = this.auction!;
    final active = auction.activeIndex;
    if (ownerOf(tileIndex) != active || auction.offers.containsKey(active)) {
      return this;
    }
    return _nextInAuction(
      offers: {...auction.offers, active: tileIndex},
      left: auction.left,
    );
  }

  /// Takes the active player out of the auction. Without the host it is over.
  GameState leaveAuction() {
    final auction = this.auction!;
    return _nextInAuction(
      offers: auction.offers,
      left: {
        ...auction.left,
        if (isHostActive)
          for (var i = 0; i < players.length; i++)
            if (i != currentIndex) i,
        if (!isHostActive) auction.activeIndex,
      },
    ).copyWith(event: const AuctionCancelled());
  }

  GameState _nextInAuction({
    required Map<int, int> offers,
    required Set<int> left,
  }) {
    var next = currentIndex;
    for (var i = 1; i < players.length; i++) {
      final index = (currentIndex + i) % players.length;
      if (offers.containsKey(index) || left.contains(index)) continue;
      next = index;
      break;
    }
    return copyWith(
      auction: Auction(activeIndex: next, offers: offers, left: left),
      // Everyone gets the full time to choose.
      secondsLeft: GameState.turnSeconds,
    );
  }

  bool canTradeWith(int partner) =>
      isHostChoosing &&
      partner != currentIndex &&
      auction!.offers.containsKey(partner);

  /// Swaps the cities of the host and [partner], with their upgrades.
  GameState tradeWith(int partner) {
    if (!canTradeWith(partner)) return this;
    final given = auction!.offers[currentIndex]!;
    final received = auction!.offers[partner]!;

    GamePlayer swap(GamePlayer player, int gives, int gets) => player.copyWith(
      cities: {...player.cities, gets: levelOf(gets)}..remove(gives),
    );

    return copyWith(
      players: [
        for (final (index, player) in players.indexed)
          if (index == currentIndex)
            swap(player, given, received)
          else if (index == partner)
            swap(player, received, given)
          else
            player,
      ],
      event: BoxesTraded(partner),
    );
  }

  /// The robot's answer to the city of the host: its best one that is not
  /// worth more. As the host it puts up its cheapest one. Null when it has
  /// none, and cancels.
  int? get robotItem {
    final cities = auctionPlayer.cities.keys.toList()
      ..sort((a, b) => purchasePriceOf(a).compareTo(purchasePriceOf(b)));
    if (isHostActive) return cities.firstOrNull;
    final limit = purchasePriceOf(auction!.offers[currentIndex]!);
    return cities.where((city) => purchasePriceOf(city) <= limit).lastOrNull;
  }

  /// Whom the robot trades with as the host: only for as much as it gives.
  int? get robotPartner {
    final offers = auction!.offers;
    final given = purchasePriceOf(offers[currentIndex]!);
    for (final MapEntry(key: player, value: city) in offers.entries) {
      if (canTradeWith(player) && purchasePriceOf(city) >= given) return player;
    }
    return null;
  }
}
