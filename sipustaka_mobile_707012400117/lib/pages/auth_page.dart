import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/auth_state.dart';
import '../widgets/common.dart';

class AuthPage extends StatefulWidget {
  final bool register;
  const AuthPage({super.key,this.register=false});
  @override State<AuthPage> createState()=>_AuthPageState();
}
class _AuthPageState extends State<AuthPage> {
  final name=TextEditingController(),email=TextEditingController(),password=TextEditingController();
  final key=GlobalKey<FormState>();
  bool hidden=true;
  @override void dispose(){name.dispose();email.dispose();password.dispose();super.dispose();}
  Future<void> submit() async {
    if(!key.currentState!.validate())return;
    final cubit=context.read<AuthCubit>();
    final ok=widget.register
      ? await cubit.register(name.text.trim(),email.text.trim(),password.text)
      : await cubit.login(email.text.trim(),password.text);
    if(!mounted)return;
    if(ok){snack(context,widget.register?'Registrasi berhasil. Silakan login.':'Login berhasil');Navigator.pop(context,true);}
    else snack(context,cubit.state.error??'Gagal');
  }
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(widget.register?'Registrasi':'Login')),
    body:BlocBuilder<AuthCubit,AuthState>(builder:(context,state)=>Center(child:SingleChildScrollView(
      padding:const EdgeInsets.all(24),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:460),
      child:Form(key:key,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Icon(widget.register?Icons.person_add_alt_1:Icons.lock_outline,size:60,color:Theme.of(context).colorScheme.primary),
        const SizedBox(height:16),Text(widget.register?'Buat akun baru':'Selamat datang kembali',style:Theme.of(context).textTheme.headlineSmall,textAlign:TextAlign.center),
        const SizedBox(height:24),
        if(widget.register)...[TextFormField(controller:name,decoration:const InputDecoration(labelText:'Nama'),validator:(v)=>v==null||v.trim().isEmpty?'Nama wajib diisi':null),const SizedBox(height:12)],
        TextFormField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Email'),validator:(v)=>v==null||!v.contains('@')?'Email tidak valid':null),
        const SizedBox(height:12),
        TextFormField(controller:password,obscureText:hidden,decoration:InputDecoration(labelText:'Password',suffixIcon:IconButton(onPressed:()=>setState(()=>hidden=!hidden),icon:Icon(hidden?Icons.visibility:Icons.visibility_off))),validator:(v)=>v==null||v.isEmpty?'Password wajib diisi':null),
        const SizedBox(height:20),
        FilledButton(onPressed:state.loading?null:submit,child:state.loading?const SizedBox(height:22,width:22,child:CircularProgressIndicator(strokeWidth:2)):Text(widget.register?'Daftar':'Masuk')),
        if(!widget.register) TextButton(onPressed:state.loading?null:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const AuthPage(register:true))),child:const Text('Belum punya akun? Daftar'))
      ])))))));
}
