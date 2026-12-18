import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../../core/state/load_cubit.dart';
import '../../../../core/widgets/common.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/labels.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/job.dart';
import '../../domain/job_rules.dart';
import '../../domain/reference_data.dart';
import '../editor_cubit.dart';
import '../widgets/job_preview.dart';
import '../widgets/logo_field.dart';
import '../widgets/rich_text_editor.dart';

class JobEditorScreen extends StatelessWidget {
  const JobEditorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<LoadCubit<EditorData>, LoadState<EditorData>>(
      builder: (context, state) {
        final data = state.data;
        if (data != null) return _EditorForm(data: data);
        return Scaffold(
          appBar: AppBar(title: Text(l10n.editJob)),
          body: LoadView<EditorData>(
            status: state.status,
            data: null,
            error: state.error,
            onRetry: context.read<LoadCubit<EditorData>>().load,
            builder: (context, _) => const SizedBox.shrink(),
          ),
        );
      },
    );
  }
}

class _EditorForm extends StatefulWidget {
  const _EditorForm({required this.data});

  final EditorData data;

  @override
  State<_EditorForm> createState() => _EditorFormState();
}

class _EditorFormState extends State<_EditorForm> {
  late final Job _initial = widget.data.job;
  late final _titleEn = TextEditingController(text: _initial.titleEn);
  late final _titleAr = TextEditingController(text: _initial.titleAr);
  late final _descriptionEn = RichTextController(text: _initial.descriptionEn);
  late final _descriptionAr = RichTextController(text: _initial.descriptionAr);
  late final _applyUrl = TextEditingController(text: _initial.applyUrl);
  late final _requirementsEn = RichTextController(
    text: _initial.requirementsEn,
  );
  late final _requirementsAr = RichTextController(
    text: _initial.requirementsAr,
  );
  late final _salary = TextEditingController(text: _initial.salaryText);
  late final _companyName = TextEditingController(text: _initial.companyName);

  late Uint8List? _logo = _initial.companyLogo;
  late bool _logoRemoved = _initial.logoRemoved;
  late String? _categoryId = _initial.categoryId;
  late String? _locationId = _initial.locationId;
  late JobType _type = _initial.type;
  late WorkMode _mode = _initial.mode;
  late ExperienceLevel _level = _initial.level;
  late JobVisibility _visibility = _initial.visibility;
  late DateTime? _expiresAt = _initial.expiresAt;

  Set<JobField> _problems = const {};
  bool _saved = false;

  bool get _isLive => _initial.status == JobStatus.published;

  @override
  void dispose() {
    for (final controller in [
      _titleEn,
      _titleAr,
      _descriptionEn,
      _descriptionAr,
      _requirementsEn,
      _requirementsAr,
      _salary,
      _applyUrl,
      _companyName,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  /// The stored logo of the company named in the form.
  String? get _storedLogo {
    final name = _companyName.text.trim().toLowerCase();
    if (name.isEmpty || _logoRemoved) return null;
    if (name == _initial.companyName.toLowerCase()) {
      return _initial.companyLogoKey;
    }
    for (final company in widget.data.companies) {
      if (company.name.toLowerCase() == name) return company.logoKey;
    }
    return null;
  }

  /// The job as the form currently describes it.
  Job _build() {
    return Job(
      id: _initial.id,
      createdAt: _initial.createdAt,
      updatedAt: _initial.updatedAt,
      titleEn: _titleEn.text.trim(),
      titleAr: _titleAr.text.trim(),
      companyName: _companyName.text.trim(),
      companyLogo: _logo,
      companyLogoKey: _initial.companyLogoKey,
      logoRemoved: _logoRemoved,
      categoryId: _categoryId,
      locationId: _locationId,
      type: _type,
      mode: _mode,
      level: _level,
      descriptionEn: _descriptionEn.text,
      descriptionAr: _descriptionAr.text,
      requirementsEn: _requirementsEn.text,
      requirementsAr: _requirementsAr.text,
      salaryText: _salary.text.trim(),
      applyUrl: _applyUrl.text.trim(),
      expiresAt: _expiresAt,
      status: _initial.status,
      visibility: _visibility,
      source: _initial.source,
      sourceUrl: _initial.sourceUrl,
      review: _initial.review,
      rejectionReason: _initial.rejectionReason,
      views: _initial.views,
      applyClicks: _initial.applyClicks,
    );
  }

  bool get _dirty => !_saved && _build() != _initial;

  /// Rebuilds for the unsaved-changes guard, and rechecks shown errors.
  void _changed() {
    setState(() {
      if (_problems.isNotEmpty) {
        _problems = _problems.intersection(
          publishProblems(_build(), dateOnly(DateTime.now())),
        );
      }
    });
  }

  Future<void> _submit({required bool publish}) async {
    final l10n = AppLocalizations.of(context);
    final job = _build();
    final today = dateOnly(DateTime.now());
    final problems = publish || _isLive
        ? publishProblems(job, today)
        : draftProblems(job);
    setState(() => _problems = problems);
    if (problems.isNotEmpty) {
      showMessage(
        ScaffoldMessenger.of(context),
        l10n.fixFields(problems.map(l10n.jobField).join(l10n.listSeparator)),
        isError: true,
      );
      return;
    }
    if (publish) {
      final confirmed = await confirm(
        context,
        title: l10n.publish,
        message: l10n.confirmPublish(job.titleEn),
        confirmLabel: l10n.publish,
      );
      if (!confirmed || !mounted) return;
    }
    final cubit = context.read<EditorCubit>();
    final navigator = Navigator.of(context);
    final success = await runAction(
      context,
      () => cubit.save(job, publish: publish),
      success: publish ? l10n.jobPublished : l10n.jobSaved,
    );
    if (success && mounted) {
      setState(() => _saved = true);
      // Wait for the guard to see the saved state before leaving.
      WidgetsBinding.instance.addPostFrameCallback((_) => navigator.maybePop());
    }
  }

  Future<void> _leave() async {
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final discard = await confirm(
      context,
      title: l10n.discardTitle,
      message: l10n.discardBody,
      confirmLabel: l10n.discard,
      destructive: true,
    );
    if (discard && mounted) {
      setState(() => _saved = true);
      WidgetsBinding.instance.addPostFrameCallback((_) => navigator.maybePop());
    }
  }

  String? _error(JobField field) {
    if (!_problems.contains(field)) return null;
    final l10n = AppLocalizations.of(context);
    return switch (field) {
      JobField.applyUrl => l10n.validationUrl,
      JobField.expiresAt => l10n.validationExpiry,
      _ => l10n.validationRequired,
    };
  }

  Future<void> _pickDate() async {
    final today = dateOnly(DateTime.now());
    final current = _expiresAt;
    final picked = await showDatePicker(
      context: context,
      initialDate: current == null || current.isBefore(today)
          ? today.add(const Duration(days: 30))
          : current,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked != null) {
      _expiresAt = picked;
      _changed();
    }
  }

  Widget _text(
    TextEditingController controller,
    String label, {
    JobField? field,
    TextDirection? direction,
    String? helper,
    Key? key,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: JobySpace.md),
      child: TextField(
        key: key,
        controller: controller,
        onChanged: (_) => _changed(),
        textDirection: direction,
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          helperMaxLines: 3,
          errorText: field == null ? null : _error(field),
        ),
      ),
    );
  }

  Widget _select<T>({
    required String label,
    required T? value,
    required Map<T, String> options,
    required ValueChanged<T?> onChanged,
    JobField? field,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: JobySpace.md),
      child: DropdownButtonFormField<T>(
        key: ValueKey('$label-$value'),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          errorText: field == null ? null : _error(field),
        ),
        items: [
          for (final entry in options.entries)
            DropdownMenuItem<T>(
              value: entry.key,
              child: Text(entry.value, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (next) {
          onChanged(next);
          _changed();
        },
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => SoftCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: JobySpace.lg),
        ...children,
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final saving = context.watch<EditorCubit>().state;
    final job = _build();
    final duplicate = job.titleEn.isEmpty
        ? null
        : findDuplicate(job, widget.data.others);
    final end = _expiresAt;

    final main = [
      _section(l10n.sectionBasics, [
        _text(
          _titleEn,
          l10n.fieldTitleEn,
          field: JobField.title,
          direction: TextDirection.ltr,
          key: const Key('titleEn'),
        ),
        _text(_titleAr, l10n.fieldTitleAr, direction: TextDirection.rtl),
        if (duplicate != null)
          Padding(
            padding: const EdgeInsets.only(bottom: JobySpace.md),
            child: Tag(
              l10n.duplicateWarning,
              color: JobyColors.warning,
              icon: Icons.warning_amber_rounded,
            ),
          ),
        _text(
          _companyName,
          l10n.fieldCompany,
          field: JobField.company,
          key: const Key('company'),
        ),
        LogoField(
          name: _companyName.text.trim(),
          bytes: _logo,
          logoKey: _storedLogo,
          onChanged: (bytes) {
            _logo = bytes;
            _logoRemoved = false;
            _changed();
          },
          onRemove: () {
            _logo = null;
            _logoRemoved = true;
            _changed();
          },
        ),
      ]),
      _section(l10n.sectionDescription, [
        RichTextEditor(
          controller: _descriptionEn,
          label: l10n.fieldDescriptionEn,
          errorText: _error(JobField.description),
          textDirection: TextDirection.ltr,
          onChanged: _changed,
          fieldKey: const Key('descriptionEn'),
        ),
        RichTextEditor(
          controller: _descriptionAr,
          label: l10n.fieldDescriptionAr,
          textDirection: TextDirection.rtl,
          onChanged: _changed,
        ),
        RichTextEditor(
          controller: _requirementsEn,
          label: l10n.fieldRequirementsEn,
          textDirection: TextDirection.ltr,
          onChanged: _changed,
        ),
        RichTextEditor(
          controller: _requirementsAr,
          label: l10n.fieldRequirementsAr,
          textDirection: TextDirection.rtl,
          onChanged: _changed,
        ),
        Text(
          l10n.descriptionHelp,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ]),
    ];

    final side = [
      _section(l10n.sectionDetails, [
        _select<String>(
          label: l10n.fieldCategory,
          value: _categoryId,
          field: JobField.category,
          options: {
            for (final category in widget.data.categories)
              if (category.active || category.id == _categoryId)
                category.id: category.name(language),
          },
          onChanged: (value) => _categoryId = value,
        ),
        _select<String>(
          label: l10n.fieldLocation,
          value: _locationId ?? '',
          // Optional: the empty id stands for "not specified".
          options: {
            '': l10n.locationNone,
            for (final location in jobLocations)
              location.id: location.name(language),
          },
          onChanged: (value) =>
              _locationId = value == null || value.isEmpty ? null : value,
        ),
        _select<JobType>(
          label: l10n.fieldType,
          value: _type,
          options: {for (final v in JobType.values) v: l10n.jobType(v)},
          onChanged: (value) => _type = value ?? _type,
        ),
        _select<WorkMode>(
          label: l10n.fieldMode,
          value: _mode,
          options: {for (final v in WorkMode.values) v: l10n.workMode(v)},
          onChanged: (value) => _mode = value ?? _mode,
        ),
        _select<ExperienceLevel>(
          label: l10n.fieldLevel,
          value: _level,
          options: {for (final v in ExperienceLevel.values) v: l10n.level(v)},
          onChanged: (value) => _level = value ?? _level,
        ),
        _text(_salary, l10n.fieldSalary, helper: l10n.salaryHelp),
      ]),
      _section(l10n.sectionPublishing, [
        _text(
          _applyUrl,
          l10n.fieldApplyUrl,
          field: JobField.applyUrl,
          direction: TextDirection.ltr,
          helper: l10n.applyUrlHelp,
          key: const Key('applyUrl'),
        ),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('closing-date'),
                onPressed: _pickDate,
                icon: const Icon(Icons.event_outlined),
                label: Text(
                  end == null
                      ? l10n.fieldExpiresAt
                      : l10n.closesOn(material.formatMediumDate(end)),
                ),
              ),
            ),
            if (end != null)
              IconButton(
                key: const Key('clear-closing-date'),
                tooltip: l10n.clearClosingDate,
                onPressed: () {
                  _expiresAt = null;
                  _changed();
                },
                icon: const Icon(Icons.close),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: JobySpace.xs),
          child: Text(
            l10n.closingDateHelp,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        if (_error(JobField.expiresAt) case final message?)
          Text(message, style: const TextStyle(color: JobyColors.error)),
        const SizedBox(height: JobySpace.md),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.visibilityLocked),
          subtitle: Text(l10n.lockedHelp),
          value: _visibility == JobVisibility.locked,
          onChanged: (locked) {
            _visibility = locked ? JobVisibility.locked : JobVisibility.public;
            _changed();
          },
        ),
      ]),
    ];

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: () => Navigator.of(context).maybePop()),
          title: Text(_initial.id.isEmpty ? l10n.newJob : l10n.editJob),
          actions: [
            IconButton(
              tooltip: l10n.preview,
              onPressed: () => showJobPreview(context, _build()),
              icon: const Icon(Icons.visibility_outlined),
            ),
          ],
        ),
        body: PageBody(
          children: [
            if (saving) const LinearProgressIndicator(),
            LayoutBuilder(
              builder: (context, constraints) => constraints.maxWidth >= 800
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: Column(children: main)),
                        const SizedBox(width: JobySpace.lg),
                        Expanded(flex: 2, child: Column(children: side)),
                      ],
                    )
                  : Column(children: [...main, ...side]),
            ),
          ],
        ),
        // Always in reach, so saving never needs a scroll to the end.
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(JobySpace.md),
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: JobySpace.md,
              runSpacing: JobySpace.xs,
              children: [
                OutlinedButton(
                  onPressed: saving ? null : () => _submit(publish: false),
                  child: Text(
                    _initial.status == JobStatus.draft
                        ? l10n.saveDraft
                        : l10n.saveChanges,
                  ),
                ),
                if (!_isLive)
                  FilledButton(
                    onPressed: saving ? null : () => _submit(publish: true),
                    child: Text(l10n.publish),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
