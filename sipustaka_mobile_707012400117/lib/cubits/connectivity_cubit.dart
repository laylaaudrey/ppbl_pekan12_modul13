import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../services/api_service.dart';

/// Status online berarti jaringan tersedia DAN API dapat diakses.
class ConnectivityCubit extends Cubit<bool> {
  ConnectivityCubit(this.api):super(false);
  final ApiService api;
  final Connectivity _connectivity=Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _sub;
  Timer? _timer;
  bool _checking=false;
  int _generation=0;
  void startMonitoring() {
    _sub=_connectivity.onConnectivityChanged.listen((results) {
      if(results.every((r)=>r==ConnectivityResult.none)) {
        _generation++;
        if(!isClosed)emit(false);
      } else {unawaited(check());}
    });
    _timer=Timer.periodic(const Duration(seconds:8),(_)=>unawaited(check()));
    unawaited(check());
  }
  Future<void> check() async {
    if(_checking || isClosed)return;
    _checking=true;
    final generation=_generation;
    try {
      final results=await _connectivity.checkConnectivity();
      final hasNetwork=results.any((r)=>r!=ConnectivityResult.none);
      final online=hasNetwork && await api.reachable();
      if(!isClosed && generation==_generation)emit(online);
    } catch(_) {if(!isClosed)emit(false);}
    finally {_checking=false;}
  }
  @override Future<void> close() async {
    _timer?.cancel();
    await _sub?.cancel();
    return super.close();
  }
}
