import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sipustaka_mobile_707012400117/models/user.dart';
import 'package:sipustaka_mobile_707012400117/services/local_db.dart';
import 'package:sipustaka_mobile_707012400117/services/api_service.dart';
import 'package:sipustaka_mobile_707012400117/services/api_exception.dart';
import 'package:sipustaka_mobile_707012400117/cubits/auth_cubit.dart';
import 'package:sipustaka_mobile_707012400117/cubits/theme_cubit.dart';
import 'package:sipustaka_mobile_707012400117/models/book.dart';
import 'package:sipustaka_mobile_707012400117/models/loan.dart';
import 'package:sipustaka_mobile_707012400117/cubits/book_cubit.dart';
import 'package:sipustaka_mobile_707012400117/cubits/loan_cubit.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late LocalDb db;
  setUp(() {db=LocalDb(factory:databaseFactoryFfi,databasePath:inMemoryDatabasePath);});
  tearDown(() async {await db.close();});
  test('token dan user tetap tersedia saat offline; logout membersihkan sesi',()async {
    var online=true;
    final api=ApiService(db:db,baseUrl:'http://test/api',client:MockClient((r)async{
      if(!online)throw http.ClientException('offline');
      return http.Response('{"access_token":"test-token","user":{"id":1,"name":"A","email":"a@example.com"}}',200);
    }));
    final c=AuthCubit(api);
    expect(await c.login('a@example.com','password123'),true);
    expect(await db.getToken(),'test-token');
    expect((await db.getSessionUser())?.id,1);
    await c.close();
    online=false;
    final restored=AuthCubit(api);
    await restored.restore();
    expect(restored.state.user?.id,1);
    await restored.logout();
    expect(await db.getToken(),isNull);
    expect(restored.state.user,isNull);
    await restored.close();
  });
  test('tema dark tersimpan di settings',()async{
    final c=ThemeCubit(db,ThemeMode.light);
    await c.toggle();
    expect(await ThemeCubit.loadSavedTheme(db),ThemeMode.dark);
    await c.toggle();
    expect(await db.getSetting('theme_mode'),'light');
    await c.close();
  });
  for(final code in [401,403,404,409,422]) {
    test('HTTP $code dipetakan ke ApiException',() async {
      final api=ApiService(db:db,baseUrl:'http://test/api',client:MockClient((r)async=>
        http.Response('{"message":"Pesan backend","errors":{"email":["Alamat tidak valid"]}}',code)));
      await expectLater(api.request('GET','/example'),throwsA(isA<ApiException>()
        .having((e)=>e.statusCode,'status',code)));
    });
  }

  final item=<String,dynamic>{'id':1,'judul':'Buku','penulis':'Penulis','penerbit':'Penerbit','tahun_terbit':2025,'stok':3,'cover_url':null};
  test('model buku dan loan round trip SQLite',() {
    final book=Book.fromJson(item);
    expect(Book.fromMap(book.toMap()).judul,'Buku');
    final loan=Loan.fromJson({'id':9,'book_id':1,'user_id':1,'tanggal_pinjam':'2026-01-01','status':'Dipinjam','book':item});
    expect(Loan.fromMap(loan.toMap()).book?.judul,'Buku');
  });
  test('BookCubit cache-first dan detail offline',() async {
    var online=true;
    final api=ApiService(db:db,baseUrl:'http://test/api',client:MockClient((r)async{
      if(!online)throw http.ClientException('offline');
      return http.Response(jsonEncode([item]),200);
    }));
    final c=BookCubit(api);
    await c.load();
    expect(c.state.items.single.judul,'Buku');
    expect(c.state.lastSync,isNotNull);
    online=false;
    await c.close();
    final offline=BookCubit(api);
    await offline.load();
    expect(offline.state.offline,true);
    expect(offline.state.items.single.id,1);
    expect((await offline.detail(1))?.judul,'Buku');
    await offline.close();
  });
  test('cache loan privat dibersihkan ketika logout',() async {
    final user=User(id:1,name:'A',email:'a@example.com');
    await db.saveSession('test-token',user);
    await db.replaceRows('loans','user:1',[Loan.fromJson({'id':9,'book_id':1,'user_id':1,'tanggal_pinjam':'2026-01-01','status':'Dipinjam','book':item}).toMap()],DateTime.now());
    expect(await db.readRows('loans','user:1'),hasLength(1));
    expect(await db.readRows('loans','user:2'),isEmpty);
    await db.clearSession();
    expect(await db.readRows('loans','user:1'),isEmpty);
  });

}
