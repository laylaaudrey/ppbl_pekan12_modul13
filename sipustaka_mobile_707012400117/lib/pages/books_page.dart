import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/book.dart';
import '../models/user.dart';
import '../cubits/book_cubit.dart';
import '../cubits/book_state.dart';
import '../cubits/loan_cubit.dart';
import '../services/api_service.dart';
import '../widgets/common.dart';
import 'book_form_page.dart';
import 'book_detail_page.dart';

class BooksPage extends StatefulWidget {
  final User? user;
  const BooksPage({super.key,this.user});
  @override State<BooksPage> createState()=>_BooksPageState();
}
class _BooksPageState extends State<BooksPage>{
  String query='';
  @override Widget build(BuildContext context)=>BlocBuilder<BookCubit,BookState>(builder:(context,state){
    final cubit=context.read<BookCubit>();
    final api=context.read<ApiService>();
    final books=state.items.where((b)=>('${b.judul} ${b.penulis} ${b.penerbit}').toLowerCase().contains(query.toLowerCase())).toList();
    return Column(children:[
      Container(margin:const EdgeInsets.fromLTRB(16,8,16,12),padding:const EdgeInsets.all(18),width:double.infinity,
        decoration:BoxDecoration(color:Theme.of(context).colorScheme.primary,borderRadius:BorderRadius.circular(20)),
        child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('Halo, ${widget.user?.name??'Tamu'}!',style:TextStyle(color:Theme.of(context).colorScheme.onPrimary,fontSize:23,fontWeight:FontWeight.bold)),
          const SizedBox(height:5),Text('Temukan buku berikutnya.',style:TextStyle(color:Theme.of(context).colorScheme.onPrimary)),
          const SizedBox(height:12),Text('${state.items.length} judul  •  ${state.items.fold<int>(0,(total,b)=>total+b.stok)} stok tersedia',
            style:TextStyle(color:Theme.of(context).colorScheme.onPrimary,fontWeight:FontWeight.w600))
        ])),
      Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Row(children:[
        Expanded(child:TextField(onChanged:(v)=>setState(()=>query=v),decoration:const InputDecoration(hintText:'Cari judul atau penulis',prefixIcon:Icon(Icons.search)))),
        IconButton(tooltip:'Muat ulang',onPressed:state.loading?null:cubit.load,icon:const Icon(Icons.refresh)),
        if(widget.user!=null) IconButton.filled(tooltip:'Tambah buku',onPressed:state.loading?null:()=>openForm(context),icon:const Icon(Icons.add))
      ])),
      const SizedBox(height:12),
      if(state.loading)const LinearProgressIndicator(),
      Expanded(child:state.error!=null&&state.items.isEmpty?ErrorPanel(error:state.error!,retry:cubit.load):
        books.isEmpty?const EmptyPanel('Belum ada buku yang cocok.'):
        RefreshIndicator(onRefresh:cubit.load,child:ListView.separated(padding:const EdgeInsets.fromLTRB(16,0,16,20),itemCount:books.length,
          separatorBuilder:(_,__)=>const SizedBox(height:10),itemBuilder:(context,index){
            final book=books[index];return Card(elevation:0,margin:EdgeInsets.zero,child:InkWell(borderRadius:BorderRadius.circular(12),onTap:state.loading?null:()=>openDetail(context,book),child:Padding(
              padding:const EdgeInsets.all(12),child:Row(children:[
                SizedBox(width:76,child:RemotePhoto(key:ValueKey(book.coverPath),api:api,path:book.coverPath,height:100)),
                const SizedBox(width:14),
                Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Text(book.judul,style:const TextStyle(fontWeight:FontWeight.w700,fontSize:17)),
                  Text(book.penulis),Text('${book.penerbit} • ${book.tahunTerbit}',style:Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height:6),Chip(label:Text('Stok: ${book.stok}'),visualDensity:VisualDensity.compact),
                ])),const Icon(Icons.chevron_right),
              ]))));
          }))),
    ]);
  });
  void openForm(BuildContext context){
    final bookCubit=context.read<BookCubit>();
    Navigator.push(context,MaterialPageRoute(builder:(_)=>BlocProvider.value(value:bookCubit,child:const BookFormPage())));
  }
  Future<void> openDetail(BuildContext context,Book item) async{
    final bookCubit=context.read<BookCubit>();final loanCubit=context.read<LoanCubit>();final api=context.read<ApiService>();
    final book=await bookCubit.detail(item.id);
    if(!context.mounted||book==null)return;
    await Navigator.push(context,MaterialPageRoute(builder:(_)=>MultiRepositoryProvider(providers:[RepositoryProvider.value(value:api)],child:MultiBlocProvider(providers:[
      BlocProvider.value(value:bookCubit),BlocProvider.value(value:loanCubit),
    ],child:BookDetailPage(book:book,canManage:widget.user!=null)))));
  }
}
