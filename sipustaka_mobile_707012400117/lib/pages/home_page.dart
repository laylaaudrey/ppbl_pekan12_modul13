import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/auth_state.dart';
import '../cubits/book_cubit.dart';
import '../cubits/book_state.dart';
import '../cubits/loan_cubit.dart';
import '../cubits/loan_state.dart';
import '../widgets/common.dart';
import '../widgets/sync_status.dart';
import '../cubits/theme_cubit.dart';
import '../cubits/connectivity_cubit.dart';
import 'auth_page.dart';
import 'books_page.dart';
import 'loan_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override Widget build(BuildContext context)=>BlocConsumer<AuthCubit,AuthState>(
    listener:(context,state){if(state.error!=null)snack(context,state.error!);},
    builder:(context,state){
      final api=context.read<ApiService>();
      return MultiBlocProvider(key:ValueKey("${state.user?.id??0}:${state.user?.isAdmin??false}"),providers:[
        BlocProvider(create:(_)=>BookCubit(api)..load()),
        BlocProvider(create:(_)=>LoanCubit(api,userId:state.user?.id)..loadIfUser(state.user!=null)),
      ],child:HomeShell(user:state.user,loading:state.loading));
    });
}
extension _InitialLoan on LoanCubit {
  void loadIfUser(bool loggedIn){if(loggedIn)load();}
}
class HomeShell extends StatefulWidget {
  final User? user;final bool loading;
  const HomeShell({super.key,this.user,required this.loading});
  @override State<HomeShell> createState()=>_HomeShellState();
}
class _HomeShellState extends State<HomeShell>{
  int selected=0;
  @override Widget build(BuildContext context){
    final signed=widget.user!=null;
    return MultiBlocListener(listeners:[
      BlocListener<ConnectivityCubit,bool>(
        listenWhen:(before,after)=>!before && after,
        listener:(context,online) async {
          await context.read<AuthCubit>().restore();
          if(!context.mounted)return;
          await Future.wait([
            context.read<BookCubit>().reconnect(),
            if(widget.user!=null)context.read<LoanCubit>().reconnect(),
          ]);
        },
      ),

      BlocListener<BookCubit,BookState>(listener:(context,state){if(state.error!=null)snack(context,state.error!);}),
      BlocListener<LoanCubit,LoanState>(listener:(context,state){if(state.error!=null)snack(context,state.error!);}),
    ],child:Scaffold(
      appBar:AppBar(title:const Row(children:[Icon(Icons.auto_stories_rounded),SizedBox(width:10),Text('SiPustaka')]),actions:[
        BlocBuilder<ThemeCubit,ThemeMode>(builder:(context,mode)=>IconButton(
          tooltip:'Ubah tema',icon:Icon(mode==ThemeMode.dark?Icons.light_mode:Icons.dark_mode),
          onPressed:()async{
            try{await context.read<ThemeCubit>().toggle();}
            catch(e){if(context.mounted)snack(context,e.toString());}
          })),

        if(widget.loading)const Padding(padding:EdgeInsets.all(16),child:SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)))
        else if(signed) IconButton(tooltip:'Logout',icon:const Icon(Icons.logout),onPressed:()async{
          if(await confirm(context,'Keluar?','Token sesi akan dihapus.')){if(context.mounted)await context.read<AuthCubit>().logout();}
        }) else TextButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const AuthPage())),icon:const Icon(Icons.login),label:const Text('Login')),
      ]),
      body:Column(children:[
        if(signed && selected==1)
          BlocBuilder<LoanCubit,LoanState>(builder:(context,s)=>SyncStatus(
            lastSync:s.lastSync,syncing:s.syncing,offline:s.offline))
        else BlocBuilder<BookCubit,BookState>(builder:(context,s)=>SyncStatus(
          lastSync:s.lastSync,syncing:s.syncing,offline:s.offline)),
        Expanded(child:IndexedStack(index:signed?selected:0,children:[
          BooksPage(user:widget.user),if(signed)const LoanPage(),
        ])),
      ]),
      bottomNavigationBar:signed?NavigationBar(selectedIndex:selected,onDestinationSelected:(i)=>setState(()=>selected=i),destinations:const [
        NavigationDestination(icon:Icon(Icons.menu_book),label:'Koleksi'),
        NavigationDestination(icon:Icon(Icons.receipt_long_outlined),label:'Peminjaman'),
      ]):null,
    ));
  }
}
