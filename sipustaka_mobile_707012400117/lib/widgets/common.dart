import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/connectivity_cubit.dart';
import '../models/upload_file.dart';
import '../services/api_service.dart';

void snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(
      SnackBar(content:Text(message)));
}
Future<bool> confirm(BuildContext context,String title,String body) async =>
    await showDialog<bool>(context:context,builder:(context)=>AlertDialog(
      title:Text(title),content:Text(body),actions:[
        TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Batal')),
        FilledButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Ya')),
      ])) ?? false;
String dateOnly(DateTime date) =>
    '${date.year.toString().padLeft(4,'0')}-${date.month.toString().padLeft(2,'0')}-${date.day.toString().padLeft(2,'0')}';

Future<UploadFile?> pickImage(int maxMb,{bool webp=false}) async {
  // FileType.any agar format salah juga dapat diuji dan ditolak dengan pesan jelas.
  final result=await FilePicker.platform.pickFiles(type:FileType.any,withData:true);
  if (result==null) return null;
  final file=result.files.single;
  final ext=(file.extension??'').toLowerCase();
  final mimes={'jpg':'image/jpeg','jpeg':'image/jpeg','png':'image/png',if(webp)'webp':'image/webp'};
  if (!mimes.containsKey(ext)) throw Exception('Format file harus JPG, JPEG, PNG${webp?', WEBP':''}');
  if (file.size>maxMb*1024*1024) throw Exception('Ukuran file maksimal $maxMb MB');
  final bytes=file.bytes;
  if (bytes==null || bytes.isEmpty) throw Exception('File kosong atau tidak dapat dibaca');
  return UploadFile(file.name,bytes,mimes[ext]!);
}

class RemotePhoto extends StatefulWidget {
  final ApiService api;
  final String? path;
  final bool auth;
  final double height;
  const RemotePhoto({super.key,required this.api,this.path,this.auth=false,this.height=112});
  @override
  State<RemotePhoto> createState()=>_RemotePhotoState();
}
class _RemotePhotoState extends State<RemotePhoto> {
  late Future<dynamic>? future;
  void refresh(){future=widget.path==null?null:widget.api.photo(widget.path!,auth:widget.auth);}
  @override
  void initState(){super.initState();refresh();}
  @override
  void didUpdateWidget(RemotePhoto old){super.didUpdateWidget(old);if(old.path!=widget.path || old.auth!=widget.auth)refresh();}
  Widget placeholder()=>Container(height:widget.height,decoration:BoxDecoration(
    color:Theme.of(context).colorScheme.secondaryContainer,borderRadius:BorderRadius.circular(12)),
    child:const Center(child:Icon(Icons.image_outlined,size:34)));
  @override
  Widget build(BuildContext context) {
    if(future==null)return placeholder();
    return BlocListener<ConnectivityCubit,bool>(
      listenWhen:(before,after)=>!before&&after,
      listener:(context,online)=>setState(refresh),
      child:ClipRRect(borderRadius:BorderRadius.circular(12),child:FutureBuilder<dynamic>(
      future:future,builder:(context,snapshot){
        if(snapshot.hasData)return Image.memory(snapshot.data,height:widget.height,width:double.infinity,fit:BoxFit.cover,
          errorBuilder:(_,__,___)=>placeholder());
        if(snapshot.connectionState==ConnectionState.waiting)return SizedBox(height:widget.height,child:const Center(child:CircularProgressIndicator()));
        return placeholder();
      })));
  }
}
class ErrorPanel extends StatelessWidget {
  final String error; final VoidCallback retry;
  const ErrorPanel({super.key,required this.error,required this.retry});
  @override
  Widget build(BuildContext context)=>Center(child:Padding(
    padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,children:[
      const Icon(Icons.cloud_off_outlined,size:48),const SizedBox(height:12),
      Text(error,textAlign:TextAlign.center),const SizedBox(height:12),
      OutlinedButton.icon(onPressed:retry,icon:const Icon(Icons.refresh),label:const Text('Coba lagi')),
    ])));
}
class EmptyPanel extends StatelessWidget {
  final String message;const EmptyPanel(this.message,{super.key});
  @override
  Widget build(BuildContext context)=>Center(child:Padding(
    padding:const EdgeInsets.all(24),child:Text(message,textAlign:TextAlign.center)));
}
