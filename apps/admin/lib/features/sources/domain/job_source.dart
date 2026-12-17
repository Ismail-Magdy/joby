import 'package:equatable/equatable.dart';

/// The kinds of feed the collector can read.
enum SourceKind { greenhouse, lever, ashby, rss }

/// A place the collector may read job openings from. What it finds goes to the
/// review queue and is never published by itself.
class JobSourceFeed extends Equatable {
  const JobSourceFeed({
    this.id = '',
    required this.name,
    required this.kind,
    required this.url,
    this.companyName = '',
    required this.termsNote,
    this.active = false,
    this.lastRunAt,
    this.lastResult = '',
  });

  final String id;
  final String name;
  final SourceKind kind;
  final String url;

  /// The employer, when the whole feed belongs to one company.
  final String companyName;

  /// Why reading this feed is allowed. Required.
  final String termsNote;
  final bool active;
  final DateTime? lastRunAt;
  final String lastResult;

  JobSourceFeed withActive(bool value) => JobSourceFeed(
    id: id,
    name: name,
    kind: kind,
    url: url,
    companyName: companyName,
    termsNote: termsNote,
    active: value,
    lastRunAt: lastRunAt,
    lastResult: lastResult,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    kind,
    url,
    companyName,
    termsNote,
    active,
    lastRunAt,
    lastResult,
  ];
}
