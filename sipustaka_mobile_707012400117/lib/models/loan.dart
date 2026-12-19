import 'dart:convert';
import 'book.dart';
class Loan {
  final int id,bookId,userId;
  final String tanggalPinjam,status;
  final String? tanggalKembali;
  final Book? book;
  const Loan({required this.id,required this.bookId,required this.userId,required this.tanggalPinjam,
    required this.status,this.tanggalKembali,this.book});
  factory Loan.fromJson(Map<String,dynamic> j)=>Loan(
    id:int.parse(j['id'].toString()),bookId:int.parse(j['book_id'].toString()),
    userId:int.parse(j['user_id'].toString()),tanggalPinjam:j['tanggal_pinjam'].toString().split('T').first,
    tanggalKembali:j['tanggal_kembali']?.toString().split('T').first,status:j['status'].toString(),
    book:j['book'] is Map?Book.fromJson(Map<String,dynamic>.from(j['book'] as Map)):null);
  Map<String,dynamic> toMap()=>{'id':id,'book_id':bookId,'user_id':userId,
    'tanggal_pinjam':tanggalPinjam,'tanggal_kembali':tanggalKembali,
    'status':status,'book_json':book==null?null:jsonEncode(book!.toMap())};
  factory Loan.fromMap(Map<String,dynamic> map)=>Loan.fromJson({
      ...map,'book':map['book_json']==null?null:jsonDecode(map['book_json'] as String),
    });
}
