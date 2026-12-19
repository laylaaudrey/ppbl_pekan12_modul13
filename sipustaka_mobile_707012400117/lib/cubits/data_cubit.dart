import 'package:flutter_bloc/flutter_bloc.dart';
import '../services/local_db.dart';
import '../services/api_exception.dart';
import 'data_state.dart';

/// Membaca SQLite terlebih dahulu. Server tetap sumber data utama.
abstract class DataCubit<T> extends Cubit<DataState<T>> {
  DataCubit(this.db,this.table,this.scope):super(DataState<T>());
  final LocalDb db;
  final String table,scope;
  Future<void>? _pendingLoad;
  bool _mutating=false, _showing=false;
  Future<List<T>> fetch();
  T fromMap(Map<String,dynamic> m);
  Map<String,dynamic> toMap(T item);
  int idOf(T item);

  bool _networkError(Object e)=>e is ApiException &&
    (e.statusCode==0 || e.statusCode>=500);
  void _safe(DataState<T> next) {if(!isClosed)emit(next);}

  Future<void> load() async {
    if(isClosed || _mutating || _showing)return;
    final prior=_pendingLoad;
    if(prior!=null){await prior;return;}
    final work=_load();
    _pendingLoad=work;
    try {await work;} finally {_pendingLoad=null;}
  }

  // Jika koneksi kembali tepat ketika request lama masih menunggu timeout,
  // tunggu proses itu lalu mulai GET baru.
  Future<void> reconnect() async {
    await _pendingLoad;
    if(!isClosed)await load();
  }

  Future<void> _load() async {
    _safe(DataState(items:state.items,loading:state.items.isEmpty,
      syncing:true,lastSync:state.lastSync,offline:state.offline));
    try {
      final cached=(await db.readRows(table,scope)).map(fromMap).toList();
      final last=await db.getLastSync(table,scope);
      if(isClosed)return;
      _safe(DataState(items:cached,syncing:true,loading:cached.isEmpty,
        lastSync:last,offline:state.offline));
      await _sync();
    } catch(e) {
      final denied=scope!='public' && e is ApiException &&
        (e.statusCode==401 || e.statusCode==403);
      if(denied)await db.purgeScope(table,scope);
      _safe(DataState(items:denied?[]:state.items,lastSync:denied?null:state.lastSync,
        offline:_networkError(e),error:e.toString()));
    }
  }

  Future<void> _sync() async {
    final items=await fetch();
    if(isClosed)return;
    final now=DateTime.now();
    await db.replaceRows(table,scope,items.map(toMap).toList(),now);
    _safe(DataState(items:items,lastSync:now));
  }

  Future<T?> show(int id,Future<T> Function() action) async {
    if(isClosed || _mutating || _showing)return null;
    _showing=true;
    try {
      final row=await db.readRow(table,scope,id);
      final cached=row==null?null:fromMap(row);
      // Detail offline dapat dibuka tanpa menunggu proses sinkronisasi.
      if(cached!=null && (state.offline || state.syncing))return cached;
      _safe(DataState(items:state.items,loading:true,
        lastSync:state.lastSync,offline:state.offline));
      try {
        final value=await action();
        await db.saveRow(table,scope,toMap(value));
        final list=[...state.items.where((item)=>idOf(item)!=id),value]
          ..sort((a,b)=>idOf(b).compareTo(idOf(a)));
        _safe(DataState(items:list,detail:value,lastSync:state.lastSync));
        return value;
      } catch(e) {
        if(e is ApiException && e.statusCode==404) {
          await db.deleteRow(table,scope,id);
        }
        final list=e is ApiException && e.statusCode==404
          ? state.items.where((item)=>idOf(item)!=id).toList():state.items;
        if(_networkError(e) && cached!=null) {
          _safe(DataState(items:list,detail:cached,
            lastSync:state.lastSync,offline:true));
          return cached;
        }
        _safe(DataState(items:list,lastSync:state.lastSync,
          offline:_networkError(e),error:e.toString()));
        return null;
      }
    } catch(e) {
      _safe(DataState(items:state.items,lastSync:state.lastSync,error:e.toString()));
      return null;
    } finally {_showing=false;}
  }

  Future<bool> change(Future<void> Function() action) async {
    if(_mutating || _showing || isClosed)return false;
    _mutating=true;
    try {
      await _pendingLoad;
      if(isClosed)return false;
      _safe(DataState(items:state.items,loading:true,lastSync:state.lastSync));
      try {await action();}
      catch(e) {
        _safe(DataState(items:state.items,lastSync:state.lastSync,
          offline:_networkError(e),error:_networkError(e)
            ? 'Perubahan memerlukan koneksi ke Laravel. Data cache tetap tersedia.'
            :e.toString()));
        return false;
      }
      try {await _sync();}
      catch(e) {
        _safe(DataState(items:state.items,lastSync:state.lastSync,
          offline:_networkError(e),error:'Perubahan tersimpan di server, sinkronisasi gagal: $e'));
      }
      return true;
    } finally {_mutating=false;}
  }
}
