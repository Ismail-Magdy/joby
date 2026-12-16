import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/app_failure.dart';
import '../../categories/domain/categories_repository.dart';
import '../../categories/domain/category.dart';
import '../domain/job.dart';
import '../domain/jobs_repository.dart';
import '../domain/reference_data.dart';

class EditorData extends Equatable {
  const EditorData({
    required this.job,
    required this.categories,
    required this.companies,
    required this.others,
  });

  /// The job being edited, or an empty draft.
  final Job job;
  final List<Category> categories;
  final List<Company> companies;

  /// Every job, to warn about duplicates.
  final List<Job> others;

  @override
  List<Object?> get props => [job, categories, companies, others];
}

/// Loads what the editor needs and saves the result.
class EditorCubit extends Cubit<bool> {
  EditorCubit(this._jobs, this._categories, this.jobId) : super(false);

  final JobsRepository _jobs;
  final CategoriesRepository _categories;
  final String? jobId;

  Future<EditorData> load() async {
    final all = await _jobs.fetchAll();
    final categories = await _categories.fetchAll();
    final companies = await _jobs.fetchCompanies();
    final id = jobId;
    final now = DateTime.now();
    final job = id == null
        ? Job(id: '', createdAt: now, updatedAt: now)
        : all.firstWhere(
            (item) => item.id == id,
            orElse: () => throw const AppFailure(FailureCode.notFound),
          );
    return EditorData(
      job: job,
      categories: categories,
      companies: companies,
      others: all,
    );
  }

  /// The state is `true` while saving, so buttons cannot be pressed twice.
  Future<void> save(Job job, {required bool publish}) async {
    emit(true);
    try {
      await (publish ? _jobs.publish(job) : _jobs.save(job));
    } finally {
      if (!isClosed) emit(false);
    }
  }
}
