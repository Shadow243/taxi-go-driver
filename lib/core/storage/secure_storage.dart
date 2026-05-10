import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final secureStorageProvider = Provider<SecureStorage>((ref) => SecureStorage());

class SecureStorage {
  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<void> saveToken(String token) =>
      _storage.write(key: 'access_token', value: token);
  Future<String?> getToken() => _storage.read(key: 'access_token');
  Future<void> deleteToken() => _storage.delete(key: 'access_token');

  Future<void> saveUserId(int id) =>
      _storage.write(key: 'user_id', value: id.toString());
  Future<int?> getUserId() async {
    final v = await _storage.read(key: 'user_id');
    return v != null ? int.tryParse(v) : null;
  }

  Future<void> saveUserName(String name) =>
      _storage.write(key: 'user_name', value: name);
  Future<String?> getUserName() => _storage.read(key: 'user_name');

  Future<void> saveUserPhone(String phone) =>
      _storage.write(key: 'user_phone', value: phone);
  Future<String?> getUserPhone() => _storage.read(key: 'user_phone');

  Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> clearAll() => _storage.deleteAll();
}
