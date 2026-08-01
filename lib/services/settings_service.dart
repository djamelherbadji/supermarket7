import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const _keyStoreName = 'store_name';
  static const _keyStorePhone = 'store_phone';
  static const _keyStoreAddress = 'store_address';

  static Future<String> getStoreName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyStoreName) ?? 'سوبر ماركت';
  }

  static Future<String> getStorePhone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyStorePhone) ?? '';
  }

  static Future<String> getStoreAddress() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyStoreAddress) ?? '';
  }

  static Future<void> saveStoreInfo({
    required String name,
    required String phone,
    required String address,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyStoreName, name);
    await prefs.setString(_keyStorePhone, phone);
    await prefs.setString(_keyStoreAddress, address);
  }
}
