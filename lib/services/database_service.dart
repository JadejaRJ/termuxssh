import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import '../models/ssh_connection.dart';

class DatabaseService {
  static Database? _db;

  Future<Database> get _database async {
    _db ??= await _init();
    return _db!;
  }

  Future<Database> _init() async {
    final path = p.join(await getDatabasesPath(), 'ssh_connections.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, _) => db.execute('''
        CREATE TABLE connections (
          id       INTEGER PRIMARY KEY AUTOINCREMENT,
          name     TEXT NOT NULL,
          host     TEXT NOT NULL,
          port     INTEGER NOT NULL DEFAULT 22,
          username TEXT NOT NULL
        )
      '''),
    );
  }

  Future<List<SshConnection>> getAll() async {
    final db = await _database;
    final rows =
        await db.query('connections', orderBy: 'name COLLATE NOCASE ASC');
    return rows.map(SshConnection.fromMap).toList();
  }

  Future<int> insert(SshConnection c) async {
    final db = await _database;
    return db.insert('connections', c.toMap());
  }

  Future<void> update(SshConnection c) async {
    final db = await _database;
    await db.update('connections', c.toMap(),
        where: 'id = ?', whereArgs: [c.id]);
  }

  Future<void> delete(int id) async {
    final db = await _database;
    await db.delete('connections', where: 'id = ?', whereArgs: [id]);
  }
}
