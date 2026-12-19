import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// ============================================================
// CONNECTIVITY CUBIT (STATUS INTERNET)
// ============================================================
// State: true = ada jaringan (Wi-Fi / data seluler), false = tidak ada.
// Cubit ini mendengarkan perubahan jaringan dari connectivity_plus.
// Saat koneksi kembali, main.dart menjalankan sinkronisasi otomatis.
class ConnectivityCubit extends Cubit<bool> {
  final Connectivity _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  ConnectivityCubit({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity(),
      super(true); // anggap online sampai terbukti sebaliknya
  /// Mulai memantau jaringan. Dipanggil sekali saat aplikasi dibuka.
  Future<void> startMonitoring() async {
    _update(await _connectivity.checkConnectivity());
    _subscription = _connectivity.onConnectivityChanged.listen(_update);
  }

  void _update(List<ConnectivityResult> results) {
    final isOnline = results.any((r) => r != ConnectivityResult.none);
    emit(isOnline); // emit nilai yang sama tidak memicu listener
  }

  /// Hentikan stream saat Cubit ditutup agar tidak bocor memori
  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
