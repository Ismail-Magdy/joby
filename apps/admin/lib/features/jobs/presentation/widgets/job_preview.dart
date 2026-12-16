import 'package:flutter/material.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../../core/widgets/common.dart';
import '../../../../core/widgets/labels.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/job.dart';
import '../../domain/reference_data.dart';

/// How visitors will read a job, in the chosen content language.
class JobPreview extends StatefulWidget {
  const JobPreview({super.key, required this.job});

  final Job job;

  @override
  State<JobPreview> createState() => _JobPreviewState();
}

class _JobPreviewState extends State<JobPreview> {
  String? _language;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final job = widget.job;
    final language = _language ?? Localizations.localeOf(context).languageCode;
    final arabic = language == 'ar';
    final title = arabic && job.titleAr.isNotEmpty ? job.titleAr : job.titleEn;
    final description = arabic && job.descriptionAr.isNotEmpty
        ? job.descriptionAr
        : job.descriptionEn;
    final location = [
      for (final item in jobLocations)
        if (item.id == job.locationId) item.name(language),
    ].join();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'en', label: Text('English')),
              ButtonSegment(value: 'ar', label: Text('العربية')),
            ],
            selected: {language},
            onSelectionChanged: (value) =>
                setState(() => _language = value.first),
          ),
        ),
        const SizedBox(height: JobySpace.md),
        Directionality(
          textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title.isEmpty ? l10n.untitled : title,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(
                job.companyName,
                style: const TextStyle(
                  color: JobyColors.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: JobySpace.sm),
              if (job.visibility == JobVisibility.locked) ...[
                Tag(
                  l10n.lockedPreview,
                  icon: Icons.lock_outline,
                  color: JobyColors.primary,
                ),
              ] else ...[
                Wrap(
                  spacing: JobySpace.xs,
                  runSpacing: JobySpace.xs,
                  children: [
                    Tag(l10n.jobType(job.type)),
                    Tag(l10n.workMode(job.mode)),
                    Tag(l10n.level(job.level)),
                    if (location.isNotEmpty)
                      Tag(location, icon: Icons.location_on_outlined),
                  ],
                ),
                const SizedBox(height: JobySpace.md),
                ...descriptionBlocks(context, description),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Renders the description's `## ` headings and `- ` bullets.
List<Widget> descriptionBlocks(BuildContext context, String text) => [
  for (final line in text.split('\n'))
    if (line.startsWith('## '))
      Padding(
        padding: const EdgeInsets.only(top: JobySpace.md, bottom: JobySpace.xxs),
        child: Text(
          line.substring(3),
          style: Theme.of(context).textTheme.titleMedium,
        ),
      )
    else if (line.startsWith('- '))
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('•  '),
          Expanded(child: Text(line.substring(2))),
        ],
      )
    else if (line.trim().isNotEmpty)
      Text(line),
];

Future<void> showJobPreview(BuildContext context, Job job) {
  final l10n = AppLocalizations.of(context);
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.preview),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(child: JobPreview(job: job)),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.close),
        ),
      ],
    ),
  );
}
