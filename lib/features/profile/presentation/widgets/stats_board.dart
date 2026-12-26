import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../domain/game_stats.dart';

const _blue = [Color(0xFF63B4FF), Color(0xFF1F5FD0)];
const _green = [Color(0xFF6FE08A), Color(0xFF1F9E4B)];
const _red = [Color(0xFFFF8A6B), Color(0xFFD9303B)];
const _gold = [Color(0xFFFFD75E), Color(0xFFEE8F12)];
const _purple = [Color(0xFFB58BFF), Color(0xFF6A35D6)];

/// All games on top, and the ones against the robot below.
class StatsBoard extends StatelessWidget {
  const StatsBoard({super.key, required this.stats});

  final GameStats stats;

  @override
  Widget build(BuildContext context) {
    final best = stats.bestNetWorth;

    return Column(
      children: [
        _StatTile(
          icon: Icons.casino_rounded,
          colors: _blue,
          label: 'Games Played',
          value: '${stats.played}',
        ),
        const SizedBox(height: 14),
        Text(
          'Against the robot',
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: AppColors.buttonRim),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _ResultTile(
                icon: Icons.emoji_events_rounded,
                colors: _green,
                label: 'Wins',
                value: stats.wins,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ResultTile(
                icon: Icons.close_rounded,
                colors: _red,
                label: 'Losses',
                value: stats.losses,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ResultTile(
                icon: Icons.handshake_rounded,
                colors: _purple,
                label: 'Draws',
                value: stats.draws,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _WinRate(rate: stats.winRate),
        const SizedBox(height: 10),
        _StatTile(
          icon: Icons.account_balance_rounded,
          colors: _gold,
          label: 'Best Total Value',
          value: best == null ? '–' : formatMoney(best),
        ),
      ],
    );
  }
}

/// Dark plate behind every number.
class _Plate extends StatelessWidget {
  const _Plate({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: const Color(0xB30C0F30),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0x33FFFFFF), width: 1.5),
    ),
    child: child,
  );
}

class _StatIcon extends StatelessWidget {
  const _StatIcon({required this.icon, required this.colors});

  final IconData icon;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => Container(
    width: 42,
    height: 42,
    margin: const EdgeInsets.only(bottom: 4),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.white, width: 2),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
      ),
      boxShadow: [
        BoxShadow(
          color: Color.lerp(colors.last, Colors.black, 0.5)!,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Icon(icon, color: Colors.white, size: 25),
  );
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.colors,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final List<Color> colors;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return _Plate(
      child: MergeSemantics(
        child: Row(
          children: [
            _StatIcon(icon: icon, colors: colors),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: textTheme.titleMedium)),
            const SizedBox(width: 8),
            Text(
              value,
              style: textTheme.titleLarge?.copyWith(
                fontSize: 24,
                color: AppColors.buttonRim,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({
    required this.icon,
    required this.colors,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final List<Color> colors;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return _Plate(
      child: MergeSemantics(
        child: Column(
          children: [
            _StatIcon(icon: icon, colors: colors),
            const SizedBox(height: 4),
            FittedBox(
              child: Text(
                '$value',
                style: textTheme.titleLarge?.copyWith(fontSize: 24),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, style: textTheme.bodyMedium),
            ),
          ],
        ),
      ),
    );
  }
}

class _WinRate extends StatelessWidget {
  const _WinRate({required this.rate});

  final double? rate;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleMedium;
    final rate = this.rate;

    return _Plate(
      child: Column(
        children: [
          MergeSemantics(
            child: Row(
              children: [
                Expanded(child: Text('Win Rate', style: style)),
                Text(
                  rate == null ? '–' : '${(rate * 100).round()}%',
                  style: style?.copyWith(color: AppColors.buttonRim),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 14,
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: const Color(0x33FFFFFF),
              borderRadius: BorderRadius.circular(7),
            ),
            child: FractionallySizedBox(
              widthFactor: rate ?? 0,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(7),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: _green,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
