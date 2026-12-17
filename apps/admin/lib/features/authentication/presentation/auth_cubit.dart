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

  Future<void> signInWithGoogle(String idToken) =>
      _signIn(() => _repository.signInWithGoogle(idToken));

  Future<void> signInForDevelopment(String email) =>
      _signIn(() => _repository.signInForDevelopment(email));

  Future<void> _signIn(Future<AdminUser> Function() start) async {
    emit(const AuthState(submitting: true));
    try {
      final user = await start();
      emit(AuthState(user: user));
    } on AppFailure catch (error) {
      emit(AuthState(error: error.code));
    }
  }

  /// Sign-in could not even start, for example Google was unreachable.
  void signInFailed() => emit(const AuthState(error: FailureCode.network));

  /// The server ended the session.
  void expire() {
    if (state.user != null) {
      emit(const AuthState(error: FailureCode.sessionExpired));
    }
  }

  Future<void> signOut() async {
    await _repository.signOut();
    emit(const AuthState());
  }
}
