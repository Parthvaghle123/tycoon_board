import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../domain/board_tile.dart';
import 'city_colors.dart';

/// Title-deed card with the rents of a city: first by which cities of its
/// group are owned together, then by upgrade level.
class RentTable extends StatelessWidget {
  const RentTable({
    super.key,
    required this.tileIndex,
    required this.ownedCities,
    required this.level,
  });

  final int tileIndex;

  /// Board indexes of the owner's cities. The rent they lead to is
  /// highlighted when they include this city.
  final Set<int> ownedCities;
  final int level;

  /// The group's cities: this one, then the owned ones, then the others. The
  /// first n names are therefore the ones the owner has.
  List<int> get _groupCities {
    final group = boardTiles[tileIndex].group;
    final others = [
      for (final (index, tile) in boardTiles.indexed)
        if (tile.group == group && index != tileIndex) index,
    ];
    return [
      tileIndex,
      ...others.where(ownedCities.contains),
      ...others.where((index) => !ownedCities.contains(index)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final group = boardTiles[tileIndex].group!;
    final color = cityGroupColors[group]!.$2;
    final cities = _groupCities;
    final ownedCount = ownedCities.contains(tileIndex)
        ? cities.where(ownedCities.contains).length
        : 0;
    final isShort = MediaQuery.sizeOf(context).height < 640;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6DF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7CF97), width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0xFFB08B4A), offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          _SectionTitle(title: 'Rent', color: color, isShort: isShort),
          for (final (index, rent) in group.rents.indexed)
            _Highlight(
              isCurrent: level == 0 && ownedCount == index + 1,
              height: isShort ? 28 : 34,
              child: Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        children: [
                          for (final city in cities.take(index + 1))
                            _CityChip(
                              name: boardTiles[city].name,
                              color: color,
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _Rent(rent),
                ],
              ),
            ),
          if (group.isUpgradeable) ...[
            const SizedBox(height: 6),
            _SectionTitle(
              title: 'Upgrade cost and new rent',
              color: color,
              isShort: isShort,
            ),
            Row(
              children: [
                for (var i = 1; i <= CityGroup.maxLevel; i++)
                  Expanded(
                    child: _Highlight(
                      isCurrent: level == i,
                      height: isShort ? 42 : 48,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          children: [
                            Semantics(
                              label: 'Upgrade $i',
                              child: Row(
                                children: [
                                  for (var star = 0; star < i; star++)
                                    const Icon(
                                      Icons.star_rounded,
                                      size: 18,
                                      color: Color(0xFFF2A011),
                                    ),
                                ],
                              ),
                            ),
                            _Rent(group.rentAtLevel(i)),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.color,
    required this.isShort,
  });

  final String title;
  final Color color;
  final bool isShort;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    height: isShort ? 22 : 28,
    margin: const EdgeInsets.only(bottom: 2),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(10),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(title, style: Theme.of(context).textTheme.titleSmall),
    ),
  );
}

/// Gold frame around the rent that applies.
class _Highlight extends StatelessWidget {
  const _Highlight({
    required this.isCurrent,
    required this.height,
    required this.child,
  });

  final bool isCurrent;
  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    margin: const EdgeInsets.only(top: 2),
    padding: const EdgeInsets.symmetric(horizontal: 6),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: isCurrent ? const Color(0xFFFFDC73) : null,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(
        color: isCurrent ? AppColors.goldDark : Colors.transparent,
        width: 2,
      ),
    ),
    child: child,
  );
}

class _CityChip extends StatelessWidget {
  const _CityChip({required this.name, required this.color});

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(right: 4),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      name,
      style: Theme.of(context).textTheme.titleSmall
          ?.copyWith(fontSize: 14, height: 1.2),
    ),
  );
}

class _Rent extends StatelessWidget {
  const _Rent(this.amount);

  final int amount;

  @override
  Widget build(BuildContext context) => Text(
    formatMoney(amount),
    style: Theme.of(context).textTheme.titleMedium
        ?.copyWith(height: 1.1, color: const Color(0xFF4A2508)),
  );
}
