import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/book.dart';
import '../models/upload_file.dart';
import '../services/api_service.dart';
import '../cubits/book_cubit.dart';
import '../cubits/book_state.dart';
import '../widgets/common.dart';

class BookFormPage extends StatefulWidget {
  final Book? book;
  const BookFormPage({super.key,this.book});
  @override State<BookFormPage> createState()=>_BookFormPageState();
}
class _BookFormPageState extends State<BookFormPage>{
  late final Map<String,TextEditingController> fields;
  final form=GlobalKey<FormState>();UploadFile? cover;bool remove=false;
  final labels={'judul':'Judul','penulis':'Penulis','penerbit':'Penerbit','tahun_terbit':'Tahun terbit','stok':'Stok'};
  @override void initState(){
    super.initState();final b=widget.book;
    fields={'judul':TextEditingController(text:b?.judul),'penulis':TextEditingController(text:b?.penulis),
      'penerbit':TextEditingController(text:b?.penerbit),'tahun_terbit':TextEditingController(text:b?.tahunTerbit.toString()),
      'stok':TextEditingController(text:b?.stok.toString())};
  }
  @override void dispose(){for(final c in fields.values)c.dispose();super.dispose();}
  Future<void> selectCover() async{
    try{final f=await pickImage(2);if(mounted&&f!=null)setState((){cover=f;remove=false;});}
    catch(e){if(mounted)snack(context,e.toString());}
  }
  Future<void> save() async{
    if(!form.currentState!.validate())return;
    final data=fields.map((k,c)=>MapEntry(k,c.text.trim()));if(remove)data['remove_cover']='1';
    final c=context.read<BookCubit>();final ok=await c.save(data,id:widget.book?.id,cover:cover);
    if(!mounted)return;
    snack(context,ok?'Buku berhasil disimpan':c.state.error??'Gagal menyimpan');
    if(ok)Navigator.pop(context,true);
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(widget.book==null?'Tambah buku':'Ubah buku')),
    body:BlocBuilder<BookCubit,BookState>(builder:(context,state)=>Center(child:SingleChildScrollView(padding:const EdgeInsets.all(20),child:ConstrainedBox(
      constraints:const BoxConstraints(maxWidth:600),child:Form(key:form,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        if(cover!=null) ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.memory(cover!.bytes,height:190,fit:BoxFit.contain,errorBuilder:(_,__,___)=>const Text('File gambar tidak dapat ditampilkan')))
        else if(!remove&&widget.book?.coverPath!=null) RemotePhoto(api:context.read<ApiService>(),path:widget.book!.coverPath,height:190)
        else const SizedBox(height:90,child:Icon(Icons.photo_library_outlined,size:50)),
        OutlinedButton.icon(onPressed:state.loading?null:selectCover,icon:const Icon(Icons.upload_file),label:Text(cover?.name??'Pilih sampul (JPG/JPEG/PNG, maks. 2 MB)')),
        if(cover!=null||(!remove&&widget.book?.coverPath!=null))TextButton(onPressed:state.loading?null:()=>setState((){cover=null;remove=true;}),child:const Text('Hapus sampul')),
        const SizedBox(height:12),
        for(final entry in fields.entries)Padding(padding:const EdgeInsets.only(bottom:12),child:TextFormField(
          controller:entry.value,decoration:InputDecoration(labelText:labels[entry.key]),keyboardType:['stok','tahun_terbit'].contains(entry.key)?TextInputType.number:TextInputType.text,
          validator:(v)=>v==null||v.trim().isEmpty?'Wajib diisi':(['stok','tahun_terbit'].contains(entry.key)&&int.tryParse(v.trim())==null?'Masukkan angka':null))),
        FilledButton(onPressed:state.loading?null:save,child:state.loading?const SizedBox(height:20,width:20,child:CircularProgressIndicator(strokeWidth:2)):const Text('Simpan buku')),
      ])))))));
}
