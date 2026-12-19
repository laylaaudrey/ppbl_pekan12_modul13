import '../models/post.dart';
// ============================================================
// STATE POST
// ============================================================
class PostState {
 final List<Post> posts; // daftar artikel (dari server atau SQLite)
 final bool isLoading; // sedang memuat dan belum ada data sama sekali
 final bool isSaving; // sedang tambah / ubah / hapus artikel
 final bool isSyncing; // sedang sinkronisasi dengan server
 final bool isOffline; // true = data yang tampil berasal dari cache SQLite
 final DateTime? lastSync; // waktu terakhir berhasil sinkron dengan server
 final String? errorText; // error saat memuat daftar (tampil di layar)
 final String? message; // pesan untuk SnackBar
 final bool isError; // true = pesan error (merah)
 const PostState({
 this.posts = const [],
 this.isLoading = false,
 this.isSaving = false,
 this.isSyncing = false,
 this.isOffline = false,
 this.lastSync,
 this.errorText,
 this.message,
 this.isError = false,
 });
 /// Membuat salinan state dengan beberapa nilai diganti.
 /// - posts, isOffline, dan lastSync tetap memakai nilai lama
 /// jika tidak diisi.
 /// - isLoading, isSaving, isSyncing, errorText, dan message
 /// kembali ke nilai awal agar pesan lama tidak muncul lagi.
 PostState copyWith({
 List<Post>? posts,
 bool isLoading = false,
 bool isSaving = false,
 bool isSyncing = false,
 bool? isOffline,
 DateTime? lastSync,
 String? errorText,
 String? message,
 bool isError = false,
 }) {
 return PostState(
 posts: posts ?? this.posts,
 isLoading: isLoading,
 isSaving: isSaving,
 isSyncing: isSyncing,
 isOffline: isOffline ?? this.isOffline,
 lastSync: lastSync ?? this.lastSync,
 errorText: errorText,
 message: message,
 isError: isError,
 );
 }
}
