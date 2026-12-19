class DataState<T> {
  final List<T> items;
  final T? detail;
  final bool loading, syncing, offline;
  final DateTime? lastSync;
  final String? error;
  const DataState({this.items=const [],this.detail,this.loading=false,
    this.syncing=false,this.offline=false,this.lastSync,this.error});
}
