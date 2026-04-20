import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static String _key(int id) => 'ssh_pw_$id';

  Future<void> save(int id, String password) =>
      _storage.write(key: _key(id), value: password);

  Future<String> read(int id) async =>
      await _storage.read(key: _key(id)) ?? '';

  Future<void> delete(int id) => _storage.delete(key: _key(id));
}
