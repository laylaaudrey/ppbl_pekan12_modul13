import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/connectivity_cubit.dart';

class SyncStatus extends StatelessWidget {
  const SyncStatus({super.key,this.lastSync,this.syncing=false,this.offline=false});
  final DateTime? lastSync;
  final bool syncing,offline;
  @override Widget build(BuildContext context) => BlocBuilder<ConnectivityCubit,bool>(
    builder:(context,online) {
      final connected=online&&!offline;
      final colors=Theme.of(context).colorScheme;
      final last=lastSync?.toLocal();
      String two(int n)=>n.toString().padLeft(2,'0');
      final date=last==null?'Belum pernah sinkron':
        'Sinkron: ${two(last.day)}/${two(last.month)}/${last.year} ${two(last.hour)}:${two(last.minute)}:${two(last.second)}';
      return Material(color:colors.surfaceContainerHighest,child:Padding(
        padding:const EdgeInsets.symmetric(horizontal:16,vertical:8),
        child:Row(children:[
          Icon(connected?Icons.cloud_done_outlined:Icons.cloud_off_outlined,
            size:19,color:connected?colors.primary:colors.error),
          const SizedBox(width:8),
          Expanded(child:Text('${connected?"Online":"Offline • cache SQLite"}\n$date',
            style:Theme.of(context).textTheme.bodySmall)),
          if(syncing)const SizedBox(width:15,height:15,child:CircularProgressIndicator(strokeWidth:2)),
        ])));
    });
}
