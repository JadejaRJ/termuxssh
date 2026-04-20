import 'package:flutter/material.dart';
import '../models/ssh_connection.dart';
import '../services/database_service.dart';
import '../services/secure_storage_service.dart';

class ConnectionProvider extends ChangeNotifier {
  final _db = DatabaseService();
  final _secure = SecureStorageService();

  List<SshConnection> _connections = [];
  bool _loading = false;

  List<SshConnection> get connections => _connections;
  bool get loading => _loading;

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    _connections = await _db.getAll();
    _loading = false;
    notifyListeners();
  }

  Future<void> add(SshConnection conn, String password) async {
    final id = await _db.insert(conn);
    if (password.isNotEmpty) await _secure.save(id, password);
    await load();
  }

  Future<void> update(SshConnection conn, String password) async {
    await _db.update(conn);
    if (conn.id != null && password.isNotEmpty) {
      await _secure.save(conn.id!, password);
    }
    await load();
  }

  Future<void> delete(SshConnection conn) async {
    if (conn.id != null) {
      await _db.delete(conn.id!);
      await _secure.delete(conn.id!);
    }
    await load();
  }

  Future<String> getPassword(int id) => _secure.read(id);
}
