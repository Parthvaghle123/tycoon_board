import 'city_group.dart';

export 'city_group.dart';

enum TileType {
  start,
  city,
  harbor,
  chance,
  railway,
  jail,
  electricity,
  auction,
  airport;

  bool get isCorner => switch (this) {
    start || chance || jail || auction => true,
    _ => false,
  };
}

class BoardTile {
  const BoardTile(this.type, this.name) : price = null, group = null;

  const BoardTile.city(this.name, int this.price, CityGroup this.group)
    : type = TileType.city;

  const BoardTile.utility(this.type, this.name, int this.price)
    : group = CityGroup.utility;

  final TileType type;
  final String name;

  /// Set for cities and utilities, the tiles that can be bought.
  final int? price;
  final CityGroup? group;
}

/// Every tile in walking order: clockwise from START in the bottom-left
/// corner. The corners are at 0, 7, 14 and 21.
const boardTiles = [
  BoardTile(TileType.start, 'Start'),
  BoardTile.city('Rio', 100, CityGroup.lime),
  BoardTile.city('Delhi', 100, CityGroup.lime),
  BoardTile.city('Bangkok', 130, CityGroup.blue),
  BoardTile.utility(TileType.harbor, 'Harbor', 135),
  BoardTile.city('Cairo', 150, CityGroup.blue),
  BoardTile.city('Madrid', 150, CityGroup.blue),
  BoardTile(TileType.chance, 'Chance'),
  BoardTile.city('Jakarta', 170, CityGroup.maroon),
  BoardTile.city('Berlin', 180, CityGroup.maroon),
  BoardTile.city('Moscow', 200, CityGroup.amber),
  BoardTile.utility(TileType.railway, 'Railway', 180),
  BoardTile.city('Toronto', 200, CityGroup.amber),
  BoardTile.city('Seoul', 200, CityGroup.amber),
  BoardTile(TileType.jail, 'Jail'),
  BoardTile.city('Zurich', 250, CityGroup.green),
  BoardTile.city('Riyadh', 250, CityGroup.green),
  BoardTile.city('Sydney', 300, CityGroup.brown),
  BoardTile.utility(TileType.electricity, 'Electricity', 230),
  BoardTile.city('Beijing', 300, CityGroup.brown),
  BoardTile.city('Dubai', 300, CityGroup.brown),
  BoardTile(TileType.auction, 'Auction'),
  BoardTile.city('Paris', 350, CityGroup.purple),
  BoardTile.city('Hong Kong', 350, CityGroup.purple),
  BoardTile.city('London', 420, CityGroup.red),
  BoardTile.utility(TileType.airport, 'Airport', 250),
  BoardTile.city('Tokyo', 420, CityGroup.red),
  BoardTile.city('New York', 450, CityGroup.red),
];
