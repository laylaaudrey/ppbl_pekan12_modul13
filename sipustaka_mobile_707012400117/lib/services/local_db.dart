import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import '../models/user.dart';

/// Singleton database lokal; Future dibagikan agar beberapa Cubit tidak
/// membuka database yang sama secara bersamaan.
class LocalDb {
  LocalDb({DatabaseFactory? factory, String? databasePath})
      : _factory = factory, _databasePath = databasePath;
  static final instance = LocalDb();
  final DatabaseFactory? _factory;
  final String? _databasePath;
  Future<Database>? _opening;
  static const tables = ['books','loans'];

  Future<Database> get database => _opening ??= _open();
  Future<Database> _open() async {
    final factory = _factory ?? databaseFactory;
    final name = _databasePath ?? (kIsWeb ? 'sipustaka_mobile_nim_modul13.db'
      : path.join(await factory.getDatabasesPath(), 'sipustaka_mobile_nim_modul13.db'));
    return factory.openDatabase(name, options: OpenDatabaseOptions(
      version: 1, onCreate: (db, version) async {
      await db.execute('''CREATE TABLE session (
        id INTEGER PRIMARY KEY CHECK(id=1), token TEXT NOT NULL,
        user_id INTEGER NOT NULL, name TEXT NOT NULL, email TEXT NOT NULL,
        login_at TEXT NOT NULL)''');
      await db.execute('''CREATE TABLE settings (
        key TEXT PRIMARY KEY, value TEXT NOT NULL)''');
      await db.execute('''CREATE TABLE books (
        scope TEXT NOT NULL, id INTEGER NOT NULL, judul TEXT NOT NULL,
        penulis TEXT NOT NULL, penerbit TEXT NOT NULL, tahun_terbit INTEGER NOT NULL,
        stok INTEGER NOT NULL, cover_url TEXT, updated_at TEXT,
        PRIMARY KEY(scope,id))''');
      await db.execute('''CREATE TABLE loans (
        scope TEXT NOT NULL, id INTEGER NOT NULL, book_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL, tanggal_pinjam TEXT NOT NULL, tanggal_kembali TEXT,
        status TEXT NOT NULL, book_json TEXT, PRIMARY KEY(scope,id))''');
      await db.execute('''CREATE TABLE images (
        scope TEXT NOT NULL, path TEXT NOT NULL, bytes BLOB NOT NULL,
        PRIMARY KEY(scope,path))''');
    }));
  }

  Future<void> saveSession(String token, User user) async {
    final db = await database;
    await db.insert('session', {'id':1,'token':token,...user.toMap(),
      'login_at':DateTime.now().toIso8601String()},
      conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> getToken() async {
    final rows = await (await database).query('session', where:'id=1');
    return rows.isEmpty ? null : rows.first['token'] as String;
  }

  Future<User?> getSessionUser() async {
    final rows = await (await database).query('session', where:'id=1');
    return rows.isEmpty ? null : User.fromMap(rows.first);
  }

  Future<void> updateSessionUser(User user) async {
    await (await database).update('session',user.toMap(),where:'id=1');
  }

  // Cache privat tidak boleh terlihat oleh akun lain setelah logout.
  Future<void> clearSession() async {
    await (await database).transaction((txn) async {
      await txn.delete('session');
      for (final table in [...tables,'images']) {
        await txn.delete(table,where:'scope != ?',whereArgs:['public']);
      }
      await txn.delete('settings',where:"key LIKE 'sync:%' AND key NOT LIKE '%:public'");
    });
  }

  Future<String?> getSetting(String key) async {
    final rows=await (await database).query('settings',
      where:'key=?',whereArgs:[key]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }
  Future<void> saveSetting(String key,String value) async {
    await (await database).insert('settings',{'key':key,'value':value},
      conflictAlgorithm:ConflictAlgorithm.replace);
  }
  String _syncKey(String table, String scope) => 'sync:$table:$scope';
  Future<DateTime?> getLastSync(String table,String scope) async =>
      DateTime.tryParse(await getSetting(_syncKey(table,scope)) ?? '');

  Future<List<Map<String,dynamic>>> readRows(String table,String scope) async {
    return (await database).query(table,where:'scope=?',whereArgs:[scope],
      orderBy:'id DESC');
  }

  Future<Map<String,dynamic>?> readRow(String table,String scope,int id) async {
    final rows=await (await database).query(table,where:'scope=? AND id=?',
      whereArgs:[scope,id]);
    return rows.isEmpty?null:rows.first;
  }

  // Menolak penulisan cache privat jika sesi telah berganti/keluar.
  Future<bool> _allowed(DatabaseExecutor db,String scope) async {
    if(scope=='public')return true;
    final session=await db.query('session',where:'id=1');
    if(session.isEmpty)return false;
    final user=User.fromMap(session.first);
    return scope=='user:${user.id}' ||
      (scope=='admin:${user.id}' && user.isAdmin);
  }

  Future<void> replaceRows(String table,String scope,
      List<Map<String,dynamic>> rows,DateTime time) async {
    await (await database).transaction((txn) async {
      if(!await _allowed(txn,scope))return;
      await txn.delete(table,where:'scope=?',whereArgs:[scope]);
      final batch=txn.batch();
      for(final row in rows) {
        batch.insert(table,{...row,'scope':scope},
          conflictAlgorithm:ConflictAlgorithm.replace);
      }
      batch.insert('settings',{'key':_syncKey(table,scope),
        'value':time.toIso8601String()},conflictAlgorithm:ConflictAlgorithm.replace);
      await batch.commit(noResult:true);
    });
  }

  Future<void> saveRow(String table,String scope,Map<String,dynamic> row) async {
    await (await database).transaction((txn) async {
      if(!await _allowed(txn,scope))return;
      await txn.insert(table,{...row,'scope':scope},
        conflictAlgorithm:ConflictAlgorithm.replace);
    });
  }
  Future<void> purgeScope(String table,String scope) async {
    await (await database).transaction((txn) async {
      await txn.delete(table,where:'scope=?',whereArgs:[scope]);
      await txn.delete('settings',where:'key=?',whereArgs:[_syncKey(table,scope)]);
    });
  }
  Future<void> deleteRow(String table,String scope,int id) async {
    await (await database).delete(table,where:'scope=? AND id=?',
      whereArgs:[scope,id]);
  }
  Future<Uint8List?> getImage(String scope,String endpoint) async {
    final rows=await (await database).query('images',where:'scope=? AND path=?',
      whereArgs:[scope,endpoint]);
    if(rows.isEmpty)return null;
    final value=rows.first['bytes'];
    return value is Uint8List ? value : Uint8List.fromList(value as List<int>);
  }
  Future<void> saveImage(String scope,String endpoint,Uint8List bytes) async {
    await (await database).transaction((txn) async {
      if(!await _allowed(txn,scope))return;
      await txn.insert('images',{'scope':scope,'path':endpoint,'bytes':bytes},
        conflictAlgorithm:ConflictAlgorithm.replace);
    });
  }
  Future<void> close() async {
    if(_opening!=null)await (await _opening!).close();
    _opening=null;
  }
}
