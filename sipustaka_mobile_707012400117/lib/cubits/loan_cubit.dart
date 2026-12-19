import '../models/loan.dart';
import '../services/api_service.dart';
import 'data_cubit.dart';

class LoanCubit extends DataCubit<Loan> {
  final ApiService api;
  LoanCubit(this.api,{int? userId}):super(api.db,'loans','user:$userId');
  @override Future<List<Loan>> fetch()=>api.loans();
  @override Loan fromMap(Map<String,dynamic> row)=>Loan.fromMap(row);
  @override Map<String,dynamic> toMap(Loan loan)=>loan.toMap();
  @override int idOf(Loan item)=>item.id;
  Future<Loan?> detail(int id)=>show(id,()=>api.loan(id));
  Future<bool> borrow(int bookId,String date)=>change(()=>api.borrow(bookId,date));
  Future<bool> giveBack(int id,String date)=>change(()=>api.returnLoan(id,date));
  Future<bool> remove(int id)=>change(()=>api.deleteLoan(id));
}
