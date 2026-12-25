enum OnboardingType { welcome, multiplayer, ai }

class OnboardingItem {
  const OnboardingItem({
    required this.type,
    required this.title,
    required this.description,
    required this.image,
  });

  final OnboardingType type;
  final String title;
  final String description;
  final String image;
}
