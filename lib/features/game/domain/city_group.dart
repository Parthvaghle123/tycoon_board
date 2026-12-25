/// Tiles that belong together, with the rent of each tile in the group: the
/// cities of one colour, or the four utilities.
enum CityGroup {
  lime([10, 20], 180),
  blue([15, 30, 45], 350),
  maroon([20, 40], 450),
  amber([30, 60, 90], 650),
  green([35, 70], 550),
  brown([40, 80, 120], 650),
  purple([45, 90], 700),
  red([70, 140, 280], 800),

  /// Harbor, Railway, Electricity and Airport. They have no upgrades.
  utility([35, 70, 105, 140], 140, isUpgradeable: false);

  const CityGroup(this.rents, this.maxRent, {this.isUpgradeable = true});

  static const maxLevel = 3;

  /// Rent when the owner has one, two, … cities of the group.
  final List<int> rents;

  /// Rent of a city that has all [maxLevel] upgrades.
  final int maxRent;
  final bool isUpgradeable;

  int get cityCount => rents.length;

  /// Rent of a city with [level] upgrades. It rises in equal steps, rounded
  /// to $5, from the full group's rent to [maxRent].
  int rentAtLevel(int level) {
    final increase = (maxRent - rents.last) * level / maxLevel;
    return level == maxLevel
        ? maxRent
        : ((rents.last + increase) / 5).round() * 5;
  }

  /// Price of the upgrade that leads to [level]: the same as its new rent.
  int upgradeCost(int level) => rentAtLevel(level);
}
