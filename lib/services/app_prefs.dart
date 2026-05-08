import '../models/app_role.dart';
import 'cache_service.dart';

class AppPrefs {
  AppPrefs._();

  static const String _hasSeenOnboardingKey = 'has_seen_onboarding';
  static const String _roleKey = 'app_role';
  static const String _ownerRestaurantIdKey = 'owner_restaurant_id';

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

  // Owner-only (demo): restaurant the owner manages.
  static String? get ownerRestaurantId =>
      CacheService.instance.getString(_ownerRestaurantIdKey);

  static Future<void> setOwnerRestaurantId(String id) {
    return CacheService.instance.setString(_ownerRestaurantIdKey, id);
  }

  static Future<void> clearOwnerRestaurantId() =>
      CacheService.instance.remove(_ownerRestaurantIdKey);


}
enum AppRole {
  customer,
  owner;

  // Convert string -> AppRole
  static AppRole? tryParse(String? value) {

    if (value == null) return null;

    switch (value.toLowerCase()) {

      case 'customer':
        return AppRole.customer;

      case 'owner':
        return AppRole.owner;

      default:
        return null;
    }
  }

  // Nice display label
  String get label {

    switch (this) {

      case AppRole.customer:
        return 'Customer';

      case AppRole.owner:
        return 'Restaurant Owner';
    }
  }

  // Database/cache value
  String get value {

    switch (this) {

      case AppRole.customer:
        return 'customer';

      case AppRole.owner:
        return 'owner';
    }
  }
}

