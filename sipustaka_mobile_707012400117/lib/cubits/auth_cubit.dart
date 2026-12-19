import 'package:flutter_bloc/flutter_bloc.dart';
import '../services/api_service.dart';
import '../services/api_exception.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final ApiService api;
  AuthCubit(this.api) : super(const AuthState());
  bool _restoring=false;

  Future<void> restore() async {
    if(_restoring || state.loading || isClosed)return;
    _restoring=true;
    try {
      final token=await api.getToken();
      final saved=await api.db.getSessionUser();
      if(isClosed)return;
      if(token==null || saved==null) {emit(const AuthState());return;}
      // Offline-first: sesi lokal langsung tampil.
      emit(AuthState(user:saved));
      try {
        final user=await api.me();
        if(await api.getToken()!=token || isClosed || state.loading)return;
        await api.db.updateSessionUser(user);
        if(!isClosed)emit(AuthState(user:user));
      } on ApiException catch(e) {
        if(await api.getToken()!=token || isClosed || state.loading)return;
        if(e.statusCode==401 || e.statusCode==403) {
          await api.clearToken();
          if(!isClosed)emit(AuthState(error:e.toString()));
        } else {
          // Server mati / jaringan terputus: pertahankan user dari SQLite.
          if(!isClosed)emit(AuthState(user:saved));
        }
      }
    } catch(e) {
      if(!isClosed)emit(AuthState(user:state.user,error:e.toString()));
    } finally {_restoring=false;}
  }

  Future<bool> login(String email,String password) async {
    if(state.loading)return false;
    emit(const AuthState(loading:true));
    try {
      final user=await api.login(email,password);
      if(!isClosed)emit(AuthState(user:user));
      return true;
    } catch(e) {
      if(!isClosed)emit(AuthState(error:e.toString()));return false;
    }
  }
  Future<bool> register(String name,String email,String password) async {
    if(state.loading)return false;
    emit(const AuthState(loading:true));
    try {
      await api.register(name,email,password);
      if(!isClosed)emit(const AuthState());return true;
    } catch(e) {
      if(!isClosed)emit(AuthState(error:e.toString()));return false;
    }
  }
  Future<void> logout() async {
    emit(AuthState(loading:true,user:state.user));
    try {await api.logout();if(!isClosed)emit(const AuthState());}
    catch(e) {if(!isClosed)emit(AuthState(error:'Sesi lokal dihapus. $e'));}
  }
}
