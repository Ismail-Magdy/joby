import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/app_failure.dart';

enum LoadStatus { loading, success, failure }

class LoadState<T> extends Equatable {
  const LoadState({this.status = LoadStatus.loading, this.data, this.error});

  final LoadStatus status;

  /// Kept while reloading, so the screen does not flash after an action.
  final T? data;

  /// Why the last load failed.
  final FailureCode? error;

  @override
  List<Object?> get props => [status, data, error];
}

/// Loads one value and reloads it after every change.
class LoadCubit<T> extends Cubit<LoadState<T>> {
  LoadCubit(this._loader) : super(LoadState<T>());

  Future<T> Function() _loader;

  /// Pass [using] to load something else from now on, such as another period.
  Future<void> load({Future<T> Function()? using}) async {
    _loader = using ?? _loader;
    // The screen may be gone by the time an action finishes.
    if (isClosed) return;
    emit(LoadState<T>(data: state.data));
    try {
      final data = await _loader();
      if (!isClosed) emit(LoadState<T>(status: LoadStatus.success, data: data));
    } on Exception catch (error) {
      if (!isClosed) {
        emit(
          LoadState<T>(
            status: LoadStatus.failure,
            data: state.data,
            error: error is AppFailure ? error.code : null,
          ),
        );
      }
    }
  }

  /// Runs [action] and reloads. Errors go to the caller, which reports them.
  Future<void> mutate(Future<void> Function() action) async {
    await action();
    await load();
  }
}
