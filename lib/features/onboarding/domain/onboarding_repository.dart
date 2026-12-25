import 'onboarding_item.dart';

abstract interface class OnboardingRepository {
  List<OnboardingItem> get items;

  bool get isCompleted;

  Future<void> markCompleted();
}
