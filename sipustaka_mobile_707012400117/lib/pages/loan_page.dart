import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/loan.dart';
import '../cubits/loan_cubit.dart';
import '../cubits/loan_state.dart';
import '../cubits/book_cubit.dart';
import '../widgets/common.dart';

class LoanPage extends StatelessWidget {
  const LoanPage({super.key});
  Future<void> lookup(BuildContext context)async{
    String value='';
    final id=await showDialog<int>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Detail peminjaman'),
      content:TextField(onChanged:(v)=>value=v,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'ID peminjaman')),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Batal')),FilledButton(onPressed:()=>Navigator.pop(ctx,int.tryParse(value)),child:const Text('Cari'))]));
    if(id==null||!context.mounted)return;
    await openDetail(context,id);
  }
  Future<void> openDetail(BuildContext context,int id)async{
    final c=context.read<LoanCubit>();final books=context.read<BookCubit>();final loan=await c.detail(id);
    if(!context.mounted||loan==null)return;
    await Navigator.push(context,MaterialPageRoute(builder:(_)=>MultiBlocProvider(providers:[
      BlocProvider.value(value:c),BlocProvider.value(value:books),
    ],child:LoanDetailPage(loan:loan))));
  }
  @override Widget build(BuildContext context)=>BlocBuilder<LoanCubit,LoanState>(builder:(context,state){
    final c=context.read<LoanCubit>();
    return Column(children:[
      Padding(padding:const EdgeInsets.all(16),child:Row(children:[Expanded(child:Text('Peminjaman saya',style:Theme.of(context).textTheme.headlineSmall)),
        IconButton(tooltip:'Cari berdasarkan ID',onPressed:state.loading?null:()=>lookup(context),icon:const Icon(Icons.search)),
        IconButton(tooltip:'Muat ulang',onPressed:state.loading?null:c.load,icon:const Icon(Icons.refresh))])),
      if(state.loading)const LinearProgressIndicator(),
      Expanded(child:state.error!=null&&state.items.isEmpty?ErrorPanel(error:state.error!,retry:c.load):
        state.items.isEmpty?const EmptyPanel('Belum ada peminjaman. Pilih buku dari koleksi.'):
        RefreshIndicator(onRefresh:c.load,child:ListView.builder(padding:const EdgeInsets.all(12),itemCount:state.items.length,itemBuilder:(context,i){
          final l=state.items[i];return Card(elevation:0,child:ListTile(
            onTap:state.loading?null:()=>openDetail(context,l.id),leading:CircleAvatar(child:Icon(l.status=='Dipinjam'?Icons.schedule:Icons.check)),
            title:Text(l.book?.judul??'Buku #${l.bookId}'),subtitle:Text('#${l.id} • ${l.tanggalPinjam}\n${l.status}'),
            trailing:const Icon(Icons.chevron_right),isThreeLine:true));
        }))),
    ]);
  });
}
class LoanDetailPage extends StatelessWidget {
  final Loan loan;
  const LoanDetailPage({super.key,required this.loan});
  @override Widget build(BuildContext context)=>BlocBuilder<LoanCubit,LoanState>(builder:(context,state){
    final l=state.items.firstWhere((x)=>x.id==loan.id,orElse:()=>loan);
    final c=context.read<LoanCubit>();final books=context.read<BookCubit>();
    return Scaffold(appBar:AppBar(title:Text('Peminjaman #${l.id}')),body:ListView(padding:const EdgeInsets.all(20),children:[
      Text(l.book?.judul??'Buku #${l.bookId}',style:Theme.of(context).textTheme.headlineSmall),
      ListTile(title:const Text('Status'),subtitle:Text(l.status)),
      ListTile(title:const Text('Tanggal pinjam'),subtitle:Text(l.tanggalPinjam)),
      ListTile(title:const Text('Tanggal kembali'),subtitle:Text(l.tanggalKembali??'Belum dikembalikan')),
      if(l.status=='Dipinjam')FilledButton(onPressed:state.loading?null:()async{
        final date=await showDatePicker(context:context,initialDate:DateTime.now(),firstDate:DateTime.tryParse(l.tanggalPinjam)??DateTime(2000),lastDate:DateTime(2100));
        if(date==null||!context.mounted)return;
        final ok=await c.giveBack(l.id,dateOnly(date));if(!context.mounted)return;
        snack(context,ok?'Buku dikembalikan':c.state.error??'Gagal');if(ok)await books.load();
      },child:const Text('Kembalikan buku')),
      OutlinedButton.icon(onPressed:state.loading?null:()async{
        if(!await confirm(context,'Hapus peminjaman?','Riwayat akan dihapus dari database.'))return;
        if(!context.mounted)return;
        final ok=await c.remove(l.id);if(!context.mounted)return;
        snack(context,ok?'Peminjaman dihapus':c.state.error??'Gagal');if(ok){await books.load();if(context.mounted)Navigator.pop(context);}
      },icon:const Icon(Icons.delete_outline),label:const Text('Hapus peminjaman')),
    ]));
  });
}
