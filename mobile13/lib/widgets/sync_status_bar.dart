import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/connectivity_cubit.dart';
import '../cubits/post_cubit.dart';
import '../cubits/theme_cubit.dart';
import '../utils/helpers.dart';

// ============================================================
// BAR STATUS SINKRONISASI + TOMBOL TEMA
// ============================================================
// Menampilkan:
// - status online / offline (ConnectivityCubit & PostCubit)
// - waktu sinkronisasi terakhir (disimpan di SQLite)
// - tombol sinkronisasi manual
// - tombol ganti mode terang / gelap (ThemeCubit)
class SyncStatusBar extends StatelessWidget {
  const SyncStatusBar({super.key});
  @override
  Widget build(BuildContext context) {
    // watch: widget digambar ulang setiap state Cubit berubah
    final isOnline = context.watch<ConnectivityCubit>().state;
    final postState = context.watch<PostCubit>().state;
    final isDark = context.watch<ThemeCubit>().isDark;
    // Offline jika tidak ada jaringan ATAU server tidak bisa dihubungi
    final offline = !isOnline || postState.isOffline;
    final color = offline ? AppColors.danger : AppColors.success;
    final String text;
    if (postState.isSyncing) {
      text = 'Menyinkronkan data...';
    } else if (offline) {
      text = 'Offline • data terakhir ${formatTanggal(postState.lastSync)}';
    } else {
      text = 'Online • sinkron ${formatTanggal(postState.lastSync)}';
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
      child: Row(
        children: [
          Icon(
            offline ? Icons.cloud_off_rounded : Icons.cloud_done_rounded,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          // Tombol sinkronisasi manual
          if (postState.isSyncing)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              tooltip: 'Sinkronkan sekarang',
              icon: const Icon(Icons.sync_rounded),
              onPressed: () =>
                  context.read<PostCubit>().syncPosts(notify: true),
            ),
          // Tombol mode terang / gelap
          IconButton(
            tooltip: isDark ? 'Mode terang' : 'Mode gelap',
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
            onPressed: () => context.read<ThemeCubit>().toggleTheme(),
          ),
        ],
      ),
    );
  }
}
