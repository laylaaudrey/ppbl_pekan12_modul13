import '../models/user.dart';
class AuthState {
  final bool loading;
  final User? user;
  final String? error;
  const AuthState({this.loading = false, this.user, this.error});
}
