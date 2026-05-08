import '../models/app_role.dart';
import 'cache_service.dart';

class AppPrefs {
  AppPrefs._();

  static const String _hasSeenOnboardingKey = 'has_seen_onboarding';
  static const String _roleKey = 'app_role';

  static bool get hasSeenOnboarding =>
      CacheService.instance.getBool(_hasSeenOnboardingKey) ?? false;

  static Future<void> setHasSeenOnboarding(bool value) {
    return CacheService.instance.setBool(_hasSeenOnboardingKey, value);
  }

  static AppRole? get role =>
      AppRole.tryParse(CacheService.instance.getString(_roleKey));

  static Future<void> setRole(AppRole role) {
    return CacheService.instance.setString(_roleKey, role.name);
  }

  static Future<void> clearRole() => CacheService.instance.remove(_roleKey);
}

