import 'package:flutter/material.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../features/jobs/domain/job.dart';
import '../../l10n/app_localizations.dart';
import '../data/app_failure.dart';
import '../state/load_cubit.dart';
import 'labels.dart';

/// Loading, error and content for anything loaded by a [LoadCubit].
class LoadView<T> extends StatelessWidget {
  const LoadView({
    super.key,
    required this.status,
    required this.data,
    required this.onRetry,
    required this.builder,
    this.error,
  });

  final LoadStatus status;
  final T? data;
  final VoidCallback onRetry;
  final FailureCode? error;
  final Widget Function(BuildContext context, T data) builder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final value = data;

    if (status == LoadStatus.failure && value == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            JobyStatusView(
              icon: Icons.cloud_off_outlined,
              title: l10n.errorTitle,
              message: l10n.failure(error ?? FailureCode.network),
            ),
            const SizedBox(height: JobySpace.lg),
            FilledButton(onPressed: onRetry, child: Text(l10n.retry)),
          ],
        ),
      );
    }
    if (value == null) return Skeleton(label: l10n.loading);

    return Column(
      children: [
        if (status == LoadStatus.loading) const LinearProgressIndicator(),
        Expanded(child: builder(context, value)),
      ],
    );
  }
}

/// Placeholder blocks while content loads.
class Skeleton extends StatelessWidget {
  const Skeleton({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: ListView(
        padding: const EdgeInsets.all(JobySpace.xl),
        children: [
          const LinearProgressIndicator(),
          for (var i = 0; i < 4; i++)
            Container(
              height: 88,
              margin: const EdgeInsets.only(top: JobySpace.md),
              decoration: BoxDecoration(
                color: JobyColors.shimmerBase,
                borderRadius: BorderRadius.circular(JobyRadius.cardLarge),
              ),
            ),
        ],
      ),
    );
  }
}

/// A scrollable page body with a comfortable maximum width.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.maxWidth = 1100});

  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(JobySpace.xl),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// The mobile card: white with a soft shadow.
class SoftCard extends StatelessWidget {
  const SoftCard({super.key, required this.child, this.onTap, this.selected = false});

  final Widget child;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(JobyRadius.cardLarge);
    return Container(
      margin: const EdgeInsets.only(bottom: JobySpace.md),
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
            color: JobyColors.cardShadow,
            blurRadius: 15,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: JobyColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? JobyColors.primary : JobyColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(JobySpace.lg),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// The small rounded label of the mobile seeker card.
class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, this.color, this.icon});

  final String label;

  /// Tints the background; text stays dark enough to read.
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tint = color;
    final symbol = icon;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: JobySpace.sm,
        vertical: JobySpace.xxs,
      ),
      decoration: BoxDecoration(
        color: tint == null ? JobyColors.muted : tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(JobyRadius.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (symbol != null) ...[
            Icon(symbol, size: JobySpace.lg, color: tint ?? JobyColors.chipText),
            const SizedBox(width: JobySpace.xxs),
          ],
          // Long labels wrap instead of overflowing a narrow screen.
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: JobyFontSize.caption,
                fontWeight: FontWeight.w600,
                color: JobyColors.chipText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StatusTag extends StatelessWidget {
  const StatusTag(this.status, {super.key});

  final JobStatus status;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (status) {
      JobStatus.published => (JobyColors.success, Icons.check_circle_outline),
      JobStatus.draft => (JobyColors.primary, Icons.edit_outlined),
      JobStatus.expired => (JobyColors.warning, Icons.schedule),
      JobStatus.archived => (JobyColors.iconMuted, Icons.inventory_2_outlined),
    };
    return Tag(
      AppLocalizations.of(context).jobStatus(status),
      color: color,
      icon: icon,
    );
  }
}

/// Previous and next with the current position.
class Pager extends StatelessWidget {
  const Pager({
    super.key,
    required this.page,
    required this.pageCount,
    required this.onChanged,
  });

  final int page;
  final int pageCount;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    if (pageCount <= 1) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: l10n.previousPage,
          onPressed: page > 0 ? () => onChanged(page - 1) : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Text(l10n.pageOf(page + 1, pageCount)),
        IconButton(
          tooltip: l10n.nextPage,
          onPressed: page < pageCount - 1 ? () => onChanged(page + 1) : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}
