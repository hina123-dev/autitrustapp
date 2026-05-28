// auth_state.dart
abstract class AuthState {}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class AuthSuccess extends AuthState {
  final String message;
  final String role;
  AuthSuccess(this.message, {required this.role});
}

// New state for successful signup before profile completion
class SignupSuccess extends AuthState {
  final String uid;
  SignupSuccess(this.uid);
}

class AuthFailure extends AuthState {
  final String error;
  AuthFailure(this.error);
}