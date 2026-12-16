import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/app_failure.dart';
import '../domain/admin_user.dart';
import '../domain/auth_repository.dart';

class AuthState extends Equatable {
  const AuthState({this.user, this.submitting = false, this.error});

  final AdminUser? user;
  final bool submitting;
  final FailureCode? error;

  @override
  List<Object?> get props => [user, submitting, error];
}

/// The session, restored from the repository on start.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository) : super(const AuthState());

  final AuthRepository _repository;

  Future<void> restore() async {
    final user = await _repository.restore();
    if (user != null) emit(AuthState(user: user));
  }

  Future<void> signIn(String email, String password) async {
    emit(const AuthState(submitting: true));
    try {
      final user = await _repository.signIn(email, password);
      emit(AuthState(user: user));
    } on AppFailure catch (error) {
      emit(AuthState(error: error.code));
    }
  }

  Future<void> signOut() async {
    await _repository.signOut();
    emit(const AuthState());
  }

  Future<void> sendPasswordReset(String email) =>
      _repository.sendPasswordReset(email);
}
