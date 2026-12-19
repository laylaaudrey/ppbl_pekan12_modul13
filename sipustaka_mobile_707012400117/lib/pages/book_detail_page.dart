import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/book.dart';
import '../services/api_service.dart';
import '../cubits/book_cubit.dart';
import '../cubits/book_state.dart';
import '../cubits/loan_cubit.dart';
import '../cubits/loan_state.dart';
import '../widgets/common.dart';
import 'book_form_page.dart';

class BookDetailPage extends StatelessWidget {
  final Book book;final bool canManage;
  const BookDetailPage({super.key,required this.book,required this.canManage});
  @override Widget build(BuildContext context)=>BlocBuilder<BookCubit,BookState>(builder:(context,state){
    final b=state.items.firstWhere((v)=>v.id==book.id,orElse:()=>book);
    final c=context.read<BookCubit>();
    return Scaffold(appBar:AppBar(title:const Text('Detail buku')),body:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(20),
      child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:600),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        RemotePhoto(key:ValueKey(b.coverPath),api:context.read<ApiService>(),path:b.coverPath,height:260),
        const SizedBox(height:20),Text(b.judul,style:Theme.of(context).textTheme.headlineMedium),
        ListTile(contentPadding:EdgeInsets.zero,title:const Text('Penulis'),subtitle:Text(b.penulis)),
        ListTile(contentPadding:EdgeInsets.zero,title:const Text('Penerbit'),subtitle:Text(b.penerbit)),
        ListTile(contentPadding:EdgeInsets.zero,title:const Text('Tahun terbit'),subtitle:Text('${b.tahunTerbit}')),
        ListTile(contentPadding:EdgeInsets.zero,title:const Text('Stok tersedia'),subtitle:Text('${b.stok}')),
        if(canManage)...[
          BlocBuilder<LoanCubit,LoanState>(builder:(context,loanState)=>FilledButton.icon(
            onPressed:loanState.loading||state.loading?null:()async{
              if(!await confirm(context,'Pinjam buku?','Tanggal pinjam: ${dateOnly(DateTime.now())}'))return;
              if(!context.mounted)return;
              final loan=context.read<LoanCubit>();final ok=await loan.borrow(b.id,dateOnly(DateTime.now()));
              if(!context.mounted)return;
              snack(context,ok?'Buku berhasil dipinjam':loan.state.error??'Gagal');
              if(ok)await c.load();
            },icon:const Icon(Icons.bookmark_add),label:const Text('Pinjam buku'))),
          OutlinedButton.icon(onPressed:state.loading?null:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>BlocProvider.value(value:c,child:BookFormPage(book:b)))),
            icon:const Icon(Icons.edit),label:const Text('Ubah buku')),
          TextButton.icon(onPressed:state.loading?null:()async{
            if(!await confirm(context,'Hapus buku?','Buku dengan riwayat pinjaman tidak dapat dihapus.'))return;
            if(!context.mounted)return;
            final ok=await c.remove(b.id);if(!context.mounted)return;
            snack(context,ok?'Buku dihapus':c.state.error??'Gagal');if(ok)Navigator.pop(context);
          },icon:const Icon(Icons.delete_outline),label:const Text('Hapus buku')),
        ]else const Text('Login untuk meminjam atau mengelola buku.'),
      ])))));
  });
}
