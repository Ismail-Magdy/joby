import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/app_failure.dart';
import '../../../core/state/load_cubit.dart';
import '../../categories/domain/categories_repository.dart';
import '../../categories/domain/category.dart';
import '../domain/job.dart';
import '../domain/job_query.dart';
import '../domain/jobs_repository.dart';

class JobsState extends Equatable {
  const JobsState({
    this.status = LoadStatus.loading,
    this.jobs,
    this.categories = const [],
    this.query = const JobQuery(),
    this.selected = const {},
    this.error,
  });

  final LoadStatus status;
  final List<Job>? jobs;
  final List<Category> categories;
  final JobQuery query;
  final Set<String> selected;

  /// Why the last load failed.
  final FailureCode? error;

  JobsState copyWith({
    LoadStatus? status,
    List<Job>? jobs,
    List<Category>? categories,
    JobQuery? query,
    Set<String>? selected,
    FailureCode? error,
  }) => JobsState(
    status: status ?? this.status,
    jobs: jobs ?? this.jobs,
    categories: categories ?? this.categories,
    query: query ?? this.query,
    selected: selected ?? this.selected,
    // Each new state says whether it is an error.
    error: error,
  );

  @override
  List<Object?> get props => [
    status,
    jobs,
    categories,
    query,
    selected,
    error,
  ];
}

class JobsCubit extends Cubit<JobsState> {
  JobsCubit(this.repository, this._categories, {JobStatus? initialStatus})
    : super(JobsState(query: const JobQuery().withStatus(initialStatus)));

  final JobsRepository repository;
  final CategoriesRepository _categories;

  Future<void> load() async {
    if (isClosed) return;
    emit(state.copyWith(status: LoadStatus.loading));
    try {
      final jobs = await repository.fetchAll();
      final categories = await _categories.fetchAll();
      if (isClosed) return;
      emit(
        state.copyWith(
          status: LoadStatus.success,
          jobs: jobs,
          categories: categories,
        ),
      );
    } on Exception catch (error) {
      if (!isClosed) {
        emit(
          state.copyWith(
            status: LoadStatus.failure,
            error: error is AppFailure ? error.code : null,
          ),
        );
      }
    }
  }

  /// A new query drops the selection, so hidden rows are never acted on.
  void show(JobQuery query) =>
      emit(state.copyWith(query: query, selected: const {}));

  void toggle(String id) {
    final next = {...state.selected};
    if (!next.remove(id)) next.add(id);
    emit(state.copyWith(selected: next));
  }

  void clearSelection() => emit(state.copyWith(selected: const {}));

  Future<void> mutate(Future<void> Function(JobsRepository) action) async {
    await action(repository);
    if (isClosed) return;
    emit(state.copyWith(selected: const {}));
    await load();
  }

  Future<void> archiveSelected() => mutate((repository) async {
    for (final id in state.selected.toList()) {
      await repository.archive(id);
    }
  });
}
