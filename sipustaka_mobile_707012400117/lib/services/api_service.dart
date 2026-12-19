import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'local_db.dart';
import '../config/api_config.dart';
import '../models/user.dart';
import '../models/upload_file.dart';
import 'api_exception.dart';
import '../models/book.dart';
import '../models/loan.dart';

class ApiService {
  final http.Client client;
  final String baseUrl;
  final LocalDb db;
  ApiService({http.Client? client, String? baseUrl, LocalDb? db})
    : client = client ?? http.Client(), baseUrl = baseUrl ?? ApiConfig.baseUrl,
      db = db ?? LocalDb.instance;
  Future<String?> getToken() => db.getToken();
  Future<void> clearToken() => db.clearSession();
  Future<bool> reachable() async {
    try {
      final response=await client.get(url('/books'),
        headers:{'Accept':'application/json'}).timeout(const Duration(seconds:4));
      return response.statusCode==200 && jsonDecode(utf8.decode(response.bodyBytes)) is List;
    } catch (_) {return false;}
  }
  Uri url(String path) => Uri.parse('$baseUrl$path');

  Future<Map<String, String>> _headers({bool auth = false, bool json = false}) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (json) headers['Content-Type'] = 'application/json';
    if (auth) {
      final token = await getToken();
      if (token == null) throw const ApiException(401, 'Silakan login terlebih dahulu');
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<http.Response> _send(Future<http.Response> Function() action) async {
    late http.Response response;
    try {
      response = await action().timeout(const Duration(seconds: 15));
    } on ApiException { rethrow; }
      on TimeoutException { throw ApiException(0, 'Server tidak merespons: $baseUrl'); }
      on http.ClientException { throw ApiException(0, 'Gagal terhubung ke $baseUrl. Periksa Laravel dan CORS.'); }
      catch (_) { throw ApiException(0, 'Tidak dapat terhubung ke server $baseUrl'); }
    final code = response.statusCode;
    if (code >= 200 && code < 300) return response;
    dynamic data;
    try { data = jsonDecode(utf8.decode(response.bodyBytes)); } catch (_) { data = null; }
    const fallback = {
      401: 'Email/password salah atau sesi berakhir',
      403: 'Anda tidak memiliki hak akses',
      404: 'Data tidak ditemukan', 409: 'Terjadi konflik data',
      422: 'Data yang dimasukkan tidak valid',
      413: 'Ukuran file melebihi batas server',
    };
    var message = fallback[code] ?? 'Terjadi kesalahan pada server';
    if (data is Map) {
      if (data['message'] != null) message = data['message'].toString();
      if (code == 422 && data['errors'] is Map) {
        message = (data['errors'] as Map).values.expand((v) => v is List ? v : [v]).join('\n');
      }
    }
    throw ApiException(code, message);
  }

  dynamic _decode(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    try { return jsonDecode(utf8.decode(response.bodyBytes)); }
    catch (_) { throw const ApiException(0, 'Respons API bukan JSON. Periksa alamat endpoint.'); }
  }
  Future<dynamic> request(String method, String path,
      {bool auth = false, Map<String, dynamic>? body}) async {
    final response = await _send(() async {
      final r = http.Request(method, url(path));
      r.headers.addAll(await _headers(auth: auth, json: body != null));
      if (body != null) r.body = jsonEncode(body);
      return http.Response.fromStream(await client.send(r));
    });
    return _decode(response);
  }
  Future<dynamic> multipart(String path, Map<String, String> fields,
      {UploadFile? file, required String fileField, bool update = false}) async {
    final response = await _send(() async {
      final r = http.MultipartRequest('POST', url(path));
      r.headers.addAll(await _headers(auth: true));
      r.fields.addAll(fields);
      if (update) r.fields['_method'] = 'PATCH';
      if (file != null) {
        r.files.add(http.MultipartFile.fromBytes(fileField, file.bytes,
          filename: file.name, contentType: MediaType.parse(file.mime)));
      }
      return http.Response.fromStream(await client.send(r));
    });
    return _decode(response);
  }
  Future<Uint8List> photo(String path, {bool auth = false}) async {
    final user=auth ? await db.getSessionUser() : null;
    if(auth && user==null)throw const ApiException(401,'Silakan login terlebih dahulu');
    final scope=auth?'user:${user!.id}':'public';
    if(!auth) {
      final cached=await db.getImage(scope,path);
      if(cached!=null)return cached;
    }
    try {
      final response = await _send(() async => client.get(url(path),
        headers: await _headers(auth: auth)));
      await db.saveImage(scope,path,response.bodyBytes);
      return response.bodyBytes;
    } on ApiException catch(e) {
      if(e.statusCode==0 || e.statusCode>=500) {
        final cached=await db.getImage(scope,path);
        if(cached!=null)return cached;
      }
      rethrow;
    }
  }

  Future<void> register(String name, String email, String password) async {
    await request('POST', '/auth/register', body: {'name':name,'email':email,'password':password});
  }
  Future<User> login(String email, String password) async {
    final data = await request('POST','/auth/login',body:{'email':email,'password':password}) as Map;
    final user = User.fromJson(Map<String,dynamic>.from(data['user'] as Map));
    await db.saveSession(data['access_token'].toString(),user);
    return user;
  }
  Future<User> me() async => User.fromJson(Map<String,dynamic>.from(
      await request('GET','/auth/me',auth:true) as Map));
  Future<void> logout() async {
    try { if (await getToken() != null) await request('POST','/auth/logout',auth:true); }
    on ApiException catch (e) { if (e.statusCode != 401) rethrow; }
    finally { await clearToken(); }
  }
  
  Future<List<Book>> books() async => (await request('GET','/books') as List)
      .map((j)=>Book.fromJson(Map<String,dynamic>.from(j as Map))).toList();
  Future<Book> book(int id) async => Book.fromJson(Map<String,dynamic>.from(
      await request('GET','/books/$id') as Map));
  Future<void> saveBook(Map<String,String> data,{int? id,UploadFile? cover}) async {
    await multipart(id==null?'/books':'/books/$id',data,file:cover,fileField:'cover',update:id!=null);
  }
  Future<void> deleteBook(int id) async {await request('DELETE','/books/$id',auth:true);}
  Future<List<Loan>> loans() async => (await request('GET','/loans',auth:true) as List)
      .map((j)=>Loan.fromJson(Map<String,dynamic>.from(j as Map))).toList();
  Future<Loan> loan(int id) async => Loan.fromJson(Map<String,dynamic>.from(
      await request('GET','/loans/$id',auth:true) as Map));
  Future<void> borrow(int bookId,String date) async {
    await request('POST','/loans',auth:true,body:{'book_id':bookId,'tanggal_pinjam':date,'status':'Dipinjam'});
  }
  Future<void> returnLoan(int id,String date) async {
    await request('PATCH','/loans/$id',auth:true,body:{'status':'Dikembalikan','tanggal_kembali':date});
  }
  Future<void> deleteLoan(int id) async {await request('DELETE','/loans/$id',auth:true);}

}
