import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/post.dart';
import '../models/upload_file.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';
import 'post_state.dart';
// ============================================================
// POST CUBIT (CRUD ARTIKEL + CACHE OFFLINE SQLITE)
// ============================================================
// Strategi "offline-first":
// 1. Tampilkan dulu data dari SQLite (langsung muncul walau offline)
// 2. Ambil data terbaru dari API
// 3. Berhasil -> simpan ke SQLite, lalu tampilkan data baru
// Gagal -> tetap tampilkan data SQLite + tanda "offline"
//
// UI --> PostCubit --> ApiService --> Laravel
// |
// +-------> LocalDb (SQLite) <- cache
class PostCubit extends Cubit<PostState> {
 final ApiService api;
 final LocalDb db;
 PostCubit(this.api, this.db) : super(const PostState());
 /// READ: dipanggil saat aplikasi dibuka dan saat layar ditarik ke bawah.
 Future<void> loadPosts() async {
 // 1. Baca cache SQLite agar layar tidak kosong saat offline
 if (state.posts.isEmpty) {
 final cached = await db.getPosts();
 final lastSync = await db.getLastSync();
 emit(state.copyWith(
 posts: cached,
 lastSync: lastSync,
 isLoading: cached.isEmpty, // loading hanya jika cache kosong
 ));
 }
 // 2. Ambil data terbaru dari server
 await syncPosts();
 }
 /// SINKRONISASI: GET /posts lalu simpan hasilnya ke SQLite.
 /// Dipanggil otomatis saat internet kembali tersambung (main.dart).
 /// [notify] = true untuk menampilkan SnackBar jika berhasil.
 Future<void> syncPosts({bool notify = false}) async {
 if (state.isSyncing) return; // cegah sinkronisasi ganda
 emit(state.copyWith(isSyncing: true, isLoading: state.isLoading));
 try {
 final posts = await api.getPosts();
 final now = DateTime.now();
 await db.replacePosts(posts); // ganti seluruh cache dengan data server
 await db.saveLastSync(now);
 emit(state.copyWith(
 posts: posts,
 isOffline: false,
 lastSync: now,
 message: notify ? 'Data berhasil disinkronkan ' : null,
 ));
 } on ApiException catch (e) {
 // Gagal: data lama dari SQLite tetap ditampilkan
 emit(state.copyWith(
 isOffline: e.statusCode == 0,
 errorText: state.posts.isEmpty ? e.message : null,
 ));
 }
 }
 /// READ: ambil satu artikel terbaru (GET /posts/{id}).
 /// Jika offline, artikel diambil dari SQLite.
 Future<void> loadPostDetail(int id) async {
 try {
 final post = await api.getPost(id);
 await db.savePost(post); // artikel yang dilihat disimpan ke SQLite
 emit(state.copyWith(posts: _replacePost(post), isOffline: false));
 } on ApiException catch (e) {
 if (e.statusCode == 0) {
 // Offline: pakai versi yang tersimpan di SQLite
 final cached = await db.getPost(id);
 emit(state.copyWith(
 posts: cached == null ? state.posts : _replacePost(cached),
 isOffline: true,
 ));
 return;
 }
 if (e.statusCode == 404) {
 await db.deletePost(id); // sudah dihapus di server
 }
 emit(state.copyWith(message: e.message, isError: true));
 }
 }
 /// CREATE: tambah artikel (POST /posts). Mengembalikan true jika berhasil.
 /// [file] boleh null jika tidak ada lampiran.
 Future<bool> createPost(
 String title,
 String content, {
 UploadFile? file,
 }) async {
 emit(state.copyWith(isSaving: true));
 try {
 final newPost = await api.createPost(title, content, file: file);
 await db.savePost(newPost);
 emit(state.copyWith(
 posts: [newPost, ...state.posts], // taruh paling atas
 message: 'Post berhasil diterbitkan ',
 ));
 return true;
 } on ApiException catch (e) {
 _emitError(e);
 return false;
 }
 }
 /// UPDATE: ubah artikel (PATCH /posts/{id}). Mengembalikan true jika berhasil.
 /// [file] = file pengganti, [removeFile] = true untuk menghapus lampiran.
 Future<bool> updatePost(
 int id,
 String title,
 String content, {
 UploadFile? file,
 bool removeFile = false,
 }) async {
 emit(state.copyWith(isSaving: true));
 try {
 final updated = await api.updatePost(
 id,
 title,
 content,
 file: file,
 removeFile: removeFile,
 );
 await db.savePost(updated);
 emit(state.copyWith(
 posts: _replacePost(updated),
 message: 'Post berhasil diubah ',
 ));
 return true;
 } on ApiException catch (e) {
 // Contoh: 403 jika bukan pemilik artikel
 _emitError(e);
 return false;
 }
 }
 /// DELETE: hapus artikel (DELETE /posts/{id}). Mengembalikan true jika berhasil.
 Future<bool> deletePost(int id) async {
 emit(state.copyWith(isSaving: true));
 try {
 await api.deletePost(id);
 await db.deletePost(id);
 emit(state.copyWith(
 posts: state.posts.where((p) => p.id != id).toList(),
 message: 'Post berhasil dihapus ',
 ));
 return true;
 } on ApiException catch (e) {
 _emitError(e);
 return false;
 }
 }
 /// Menampilkan pesan error. Jika offline, pesannya dibuat lebih jelas
 /// karena tambah / ubah / hapus hanya bisa dilakukan saat online.
 void _emitError(ApiException e) {
 final offline = e.statusCode == 0;
 emit(state.copyWith(
 isOffline: offline ? true : null,
 message: offline
 ? 'Tidak ada koneksi. Tambah, ubah, dan hapus artikel '
 'hanya bisa dilakukan saat online.'
 : e.message,
 isError: true,
 ));
 }
 /// Mengganti satu post di dalam daftar dengan versi terbarunya.
 List<Post> _replacePost(Post newPost) {
 return state.posts.map((p) => p.id == newPost.id ? newPost : p).toList();
 }
}