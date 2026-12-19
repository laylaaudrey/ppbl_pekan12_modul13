import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'config/app_theme.dart';
import 'cubits/auth_cubit.dart';
import 'cubits/theme_cubit.dart';
import 'cubits/connectivity_cubit.dart';
import 'services/api_service.dart';
import 'services/local_db.dart';
import 'pages/home_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if(kIsWeb)databaseFactory=databaseFactoryFfiWeb;
  // Render dahulu: kegagalan setup database tampil sebagai pesan, bukan putih.
  runApp(const Bootstrap());
}

class Bootstrap extends StatefulWidget {
  const Bootstrap({super.key});
  @override State<Bootstrap> createState()=>_BootstrapState();
}
class _BootstrapState extends State<Bootstrap> {
  late final Future<ThemeMode> _init=ThemeCubit.loadSavedTheme(LocalDb.instance).timeout(const Duration(seconds:25));
  final api=ApiService();
  @override Widget build(BuildContext context)=>FutureBuilder<ThemeMode>(
    future:_init,builder:(context,snapshot) {
      if(snapshot.hasError) {
        return MaterialApp(debugShowCheckedModeBanner:false,home:Scaffold(
          body:Center(child:Padding(padding:const EdgeInsets.all(24),
            child:Text('Database SQLite gagal dibuka.\n'
              'Jalankan setup SQLite Web bila memakai Chrome.\n'
              '${snapshot.error}',textAlign:TextAlign.center)))));
      }
      if(!snapshot.hasData)return const MaterialApp(debugShowCheckedModeBanner:false,
        home:Scaffold(body:Center(child:CircularProgressIndicator())));
      return RepositoryProvider.value(value:api,child:MultiBlocProvider(providers:[
        BlocProvider(create:(_)=>ThemeCubit(api.db,snapshot.data!)),
        BlocProvider(create:(_)=>AuthCubit(api)..restore()),
        BlocProvider(create:(_)=>ConnectivityCubit(api)..startMonitoring()),
      ],child:const SiPustakaApp()));
    });
}

class SiPustakaApp extends StatelessWidget {
  const SiPustakaApp({super.key});
  @override Widget build(BuildContext context)=>BlocBuilder<ThemeCubit,ThemeMode>(
    builder:(context,mode)=>MaterialApp(
      title:'SiPustaka',debugShowCheckedModeBanner:false,
      theme:AppTheme.light,darkTheme:AppTheme.dark,themeMode:mode,
      home:const HomePage()));
}
