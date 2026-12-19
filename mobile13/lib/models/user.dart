// ============================================================
// MODEL USER
// ============================================================
// Model = "cetakan" data. JSON dari Laravel diubah menjadi objek Dart.
//
// Contoh JSON dari API:
// { "id": 1, "name": "Budi", "email": "budi@mail.com" }
class User {
  final int id;
  final String name;
  final String email;
  User({required this.id, required this.name, required this.email});
  // Mengubah Map (JSON) menjadi objek User
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: int.parse(json['id'].toString()),
      name: json['name'] ?? '',
      email: json['email'] ?? '',
    );
  }
  // ----------------------------------------------------------
  // Untuk SQLite (tabel session)
  // ----------------------------------------------------------
  /// Mengubah objek User menjadi Map (baris tabel session)
  Map<String, dynamic> toMap() {
    return {'user_id': id, 'name': name, 'email': email};
  }

  /// Mengubah baris tabel session menjadi objek User
  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['user_id'] as int,
      name: map['name'] as String,
      email: map['email'] as String,
    );
  }
}
