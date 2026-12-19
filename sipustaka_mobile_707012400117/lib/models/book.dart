class Book {
  final int id,tahunTerbit,stok;
  final String judul,penulis,penerbit;
  final String? coverUrl,updatedAt;
  const Book({required this.id,required this.judul,required this.penulis,required this.penerbit,
    required this.tahunTerbit,required this.stok,this.coverUrl,this.updatedAt});
  factory Book.fromJson(Map<String,dynamic> j)=>Book(
    id:int.parse(j['id'].toString()),judul:j['judul'].toString(),penulis:j['penulis'].toString(),
    penerbit:j['penerbit'].toString(),tahunTerbit:int.parse(j['tahun_terbit'].toString()),
    stok:int.parse(j['stok'].toString()),coverUrl:j['cover_url']?.toString(),updatedAt:j['updated_at']?.toString());
  Map<String,dynamic> toMap()=>{'id':id,'judul':judul,'penulis':penulis,
    'penerbit':penerbit,'tahun_terbit':tahunTerbit,'stok':stok,
    'cover_url':coverUrl,'updated_at':updatedAt};
  factory Book.fromMap(Map<String,dynamic> map)=>Book.fromJson(map);
  String? get coverPath=>coverUrl==null||coverUrl!.isEmpty?null:'/books/$id/cover?v=${Uri.encodeComponent(updatedAt??'')}';
}
