class User {
  final int id;
  final String name, email;
  const User({required this.id, required this.name, required this.email});
  factory User.fromJson(Map<String, dynamic> json) => User(
    id: int.parse(json['id'].toString()), name: json['name'].toString(),
    email: json['email'].toString());
  Map<String,dynamic> toMap() => {'user_id':id, 'name':name, 'email':email};
  factory User.fromMap(Map<String,dynamic> m) => User(
      id:(m['user_id'] as num).toInt(),name:m['name'] as String,email:m['email'] as String);
  // Domain admin dibatasi di backend; otorisasi tetap dilakukan Laravel.
  bool get isAdmin => email.toLowerCase().endsWith('@mitigasi.plus');
}
