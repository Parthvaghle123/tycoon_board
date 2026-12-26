import 'package:material_ui/material_ui.dart';

import '../../domain/onboarding_item.dart';

typedef _Feature = ({IconData icon, String label, List<Color> colors});

const _red = [Color(0xFFFF8A6B), Color(0xFFD9303B)];
const _gold = [Color(0xFFFFD75E), Color(0xFFEE8F12)];
const _green = [Color(0xFF6FE08A), Color(0xFF1F9E4B)];
const _blue = [Color(0xFF63B4FF), Color(0xFF1F5FD0)];

/// Row of badges with what the slide is about.
class OnboardingFeatures extends StatelessWidget {
  const OnboardingFeatures({super.key, required this.type});

  final OnboardingType type;

  List<_Feature> get _features => switch (type) {
    OnboardingType.welcome => const [
      (icon: Icons.location_city_rounded, label: 'Buy', colors: _blue),
      (icon: Icons.construction_rounded, label: 'Build', colors: _green),
      (icon: Icons.swap_horiz_rounded, label: 'Trade', colors: _red),
      (icon: Icons.emoji_events_rounded, label: 'Win', colors: _gold),
    ],
    OnboardingType.multiplayer => const [
      (icon: Icons.groups_rounded, label: '2–4 Players', colors: _blue),
      (icon: Icons.gavel_rounded, label: 'Auctions', colors: _red),
      (icon: Icons.emoji_events_rounded, label: 'Compete', colors: _gold),
    ],
    OnboardingType.ai => const [
      (icon: Icons.school_rounded, label: 'Practice', colors: _green),
      (icon: Icons.lightbulb_rounded, label: 'Strategy', colors: _gold),
      (icon: Icons.wifi_rounded, label: 'Online', colors: _blue),
    ],
  };

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final feature in _features)
        Expanded(child: _FeatureBadge(feature: feature)),
    ],
  );
}

class _FeatureBadge extends StatelessWidget {
  const _FeatureBadge({required this.feature});

  final _Feature feature;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        width: 46,
        height: 46,
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white, width: 2),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: feature.colors,
          ),
          boxShadow: [
            BoxShadow(
              color: Color.lerp(feature.colors.last, Colors.black, 0.5)!,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(feature.icon, color: Colors.white, size: 27),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            feature.label,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
      ),
    ],
  );
}
