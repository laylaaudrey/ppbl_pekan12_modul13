import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter/foundation.dart';

import '../models/post.dart';
import '../models/user.dart';

// ============================================================
// DATABASE LOKAL (SQLITE)
// ============================================================
// Data yang harus tetap ada walaupun aplikasi ditutup atau tidak
// ada internet disimpan di file blog_post.db pada perangkat.
//
// | Tabel | Isi |
// |----------|---------------------------------------------------|
// | session | token + data user yang sedang login (1 baris) |
// | settings | pengaturan, contoh: theme_mode = dark, last_sync |
// | posts | salinan (cache) artikel yang pernah dilihat |
class LocalDb {
  // Singleton: hanya ada satu koneksi database di seluruh aplikasi
  LocalDb._();
  static final LocalDb instance = LocalDb._();
  Database? _db;

  /// Membuka database (hanya sekali, selanjutnya memakai yang sama)
  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = kIsWeb
    ? 'blog_post.db'
    : join(await getDatabasesPath(), 'blog_post.db');
    return openDatabase(
      path,
      version: 1,
      // onCreate hanya dijalankan saat database pertama kali dibuat
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE session (
          id INTEGER PRIMARY KEY,
          token TEXT NOT NULL,
          user_id INTEGER NOT NULL,
          name TEXT NOT NULL,
          email TEXT NOT NULL,
          login_at TEXT NOT NULL
          )
          ''');
        await db.execute('''
          CREATE TABLE settings (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
          )
          ''');
        await db.execute('''
          CREATE TABLE posts (
          id INTEGER PRIMARY KEY,
          user_id INTEGER,
          title TEXT NOT NULL,
          content TEXT NOT NULL,
          file_name TEXT,
          file_url TEXT,
          created_at TEXT,
          updated_at TEXT,
          synced_at TEXT NOT NULL
          )
          ''');
      },
    );
  }

  // ----------------------------------------------------------
  // 1. SESI LOGIN (tabel session)
  // ----------------------------------------------------------
  /// Menyimpan token + data user setelah login berhasil.
  /// id selalu 1, sehingga hanya ada satu sesi yang tersimpan.
  Future<void> saveSession(String token, User user) async {
    final db = await database;
    await db.insert('session', {
      'id': 1,
      'token': token,
      ...user.toMap(), // user_id, name, email
      'login_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> getToken() async {
    final db = await database;
    final rows = await db.query('session', where: 'id = 1');
    return rows.isEmpty ? null : rows.first['token'] as String;
  }

  /// Data user yang tersimpan (dipakai saat offline)
  Future<User?> getSessionUser() async {
    final db = await database;
    final rows = await db.query('session', where: 'id = 1');
    return rows.isEmpty ? null : User.fromMap(rows.first);
  }

  /// Memperbarui data user tanpa mengganti token
  Future<void> updateSessionUser(User user) async {
    final db = await database;
    await db.update('session', user.toMap(), where: 'id = 1');
  }

  /// Menghapus sesi (logout / token tidak berlaku)
  Future<void> clearSession() async {
    final db = await database;
    await db.delete('session');
  }

  // ----------------------------------------------------------
  // 2. PENGATURAN (tabel settings)
  // ----------------------------------------------------------
  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query('settings', where: 'key = ?', whereArgs: [key]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> saveSetting(String key, String value) async {
    final db = await database;
    await db.insert('settings', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Waktu sinkronisasi terakhir (disimpan di tabel settings)
  Future<DateTime?> getLastSync() async {
    final value = await getSetting('last_sync');
    return value == null ? null : DateTime.tryParse(value);
  }

  Future<void> saveLastSync(DateTime time) =>
      saveSetting('last_sync', time.toIso8601String());
  // ----------------------------------------------------------
  // 3. CACHE ARTIKEL (tabel posts)
  // ----------------------------------------------------------
  /// Mengganti seluruh cache dengan daftar terbaru dari server.
  /// Artikel yang sudah dihapus di server ikut hilang dari HP.
  Future<void> replacePosts(List<Post> posts) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('posts');
      final batch = txn.batch();
      for (final post in posts) {
        batch.insert('posts', post.toMap());
      }
      await batch.commit(noResult: true);
    });
  }

  /// Menyimpan / memperbarui satu artikel (insert or replace)
  Future<void> savePost(Post post) async {
    final db = await database;
    await db.insert(
      'posts',
      post.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Post>> getPosts() async {
    final db = await database;
    final rows = await db.query('posts', orderBy: 'created_at DESC');
    return rows.map(Post.fromMap).toList();
  }

  Future<Post?> getPost(int id) async {
    final db = await database;
    final rows = await db.query('posts', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Post.fromMap(rows.first);
  }

  Future<void> deletePost(int id) async {
    final db = await database;
    await db.delete('posts', where: 'id = ?', whereArgs: [id]);
  }
}
