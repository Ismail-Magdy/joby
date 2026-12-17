import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../../core/state/load_cubit.dart';
import '../../../../core/widgets/common.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../shell/presentation/admin_shell.dart';
import '../../domain/categories_repository.dart';
import '../../domain/category.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key, required this.repository});

  final CategoriesRepository repository;

  Future<void> _edit(BuildContext context, [Category? category]) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<LoadCubit<List<Category>>>();
    final result = await showDialog<Category>(
      context: context,
      builder: (_) => _CategoryDialog(category: category),
    );
    if (result == null || !context.mounted) return;
    await runAction(
      context,
      () => cubit.mutate(() => repository.save(result)),
      success: l10n.categorySaved,
    );
  }

  Future<void> _delete(
    BuildContext context,
    Category category,
    List<Category> all,
  ) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<LoadCubit<List<Category>>>();
    final language = Localizations.localeOf(context).languageCode;
    final name = category.name(language);
    String? target;

    if (category.jobCount > 0) {
      // Jobs are never left without a category.
      target = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(l10n.moveJobsTitle(category.jobCount, name)),
          children: [
            for (final other in all)
              if (other.id != category.id && other.active)
                SimpleDialogOption(
                  onPressed: () => Navigator.of(context).pop(other.id),
                  child: Text(other.name(language)),
                ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.cancel),
            ),
          ],
        ),
      );
      if (target == null) return;
    } else {
      final confirmed = await confirm(
        context,
        title: l10n.delete,
        message: l10n.confirmDelete(name),
        confirmLabel: l10n.delete,
        destructive: true,
      );
      if (!confirmed) return;
    }
    if (!context.mounted) return;
    await runAction(
      context,
      () => cubit.mutate(
        () => repository.delete(category.id, reassignTo: target),
      ),
      success: l10n.categoryDeleted,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AdminShell(
      section: AdminSection.categories,
      actions: [
        FilledButton.icon(
          onPressed: () => _edit(context),
          icon: const Icon(Icons.add),
          label: Text(l10n.newCategory),
        ),
      ],
      child: BlocBuilder<LoadCubit<List<Category>>, LoadState<List<Category>>>(
        builder: (context, state) => LoadView<List<Category>>(
          status: state.status,
          data: state.data,
          error: state.error,
          onRetry: context.read<LoadCubit<List<Category>>>().load,
          builder: (context, categories) => PageBody(
            maxWidth: 800,
            children: [
              for (final category in categories)
                SoftCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              category.nameEn,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(category.nameAr),
                            Text(
                              l10n.jobsCount(category.jobCount),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Tooltip(
                        message: l10n.activeHelp,
                        child: Switch(
                          value: category.active,
                          onChanged: (active) => runAction(
                            context,
                            () => context
                                .read<LoadCubit<List<Category>>>()
                                .mutate(
                                  () => repository.save(
                                    Category(
                                      id: category.id,
                                      nameEn: category.nameEn,
                                      nameAr: category.nameAr,
                                      active: active,
                                    ),
                                  ),
                                ),
                            success: l10n.categorySaved,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.edit,
                        onPressed: () => _edit(context, category),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: l10n.delete,
                        onPressed: () =>
                            _delete(context, category, categories),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({this.category});

  final Category? category;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  final _form = GlobalKey<FormState>();
  late final _en = TextEditingController(text: widget.category?.nameEn);
  late final _ar = TextEditingController(text: widget.category?.nameAr);

  @override
  void dispose() {
    _en.dispose();
    _ar.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.of(context).pop(
      Category(
        id: widget.category?.id ?? '',
        nameEn: _en.text,
        nameAr: _ar.text,
        active: widget.category?.active ?? true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String? notEmpty(String? value) =>
        (value ?? '').trim().isEmpty ? l10n.validationRequired : null;

    return AlertDialog(
      title: Text(
        widget.category == null ? l10n.newCategory : l10n.editCategory,
      ),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _en,
                autofocus: true,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(labelText: l10n.nameEn),
                validator: notEmpty,
              ),
              const SizedBox(height: JobySpace.md),
              TextFormField(
                controller: _ar,
                textDirection: TextDirection.rtl,
                onFieldSubmitted: (_) => _save(),
                decoration: InputDecoration(labelText: l10n.nameAr),
                validator: notEmpty,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.save)),
      ],
    );
  }
}
