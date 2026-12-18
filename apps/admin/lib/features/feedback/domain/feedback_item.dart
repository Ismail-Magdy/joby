import 'package:equatable/equatable.dart';

enum FeedbackKind { complaint, suggestion, other }

/// `received` is `new` in the API.
enum FeedbackStatus {
  received('new'),
  read('read'),
  resolved('resolved');

  const FeedbackStatus(this.api);

  final String api;

  static FeedbackStatus fromApi(Object? value) => values.firstWhere(
    (status) => status.api == value,
    orElse: () => FeedbackStatus.received,
  );
}

/// A complaint or suggestion a visitor sent from the website.
class FeedbackItem extends Equatable {
  const FeedbackItem({
    required this.id,
    required this.kind,
    required this.message,
    this.name = '',
    this.contact = '',
    this.locale = 'en',
    this.status = FeedbackStatus.received,
    required this.createdAt,
  });

  final String id;
  final FeedbackKind kind;

  /// Plain text written by a visitor. Never rendered as HTML.
  final String message;
  final String name;
  final String contact;
  final String locale;
  final FeedbackStatus status;
  final DateTime createdAt;

  FeedbackItem withStatus(FeedbackStatus value) => FeedbackItem(
    id: id,
    kind: kind,
    message: message,
    name: name,
    contact: contact,
    locale: locale,
    status: value,
    createdAt: createdAt,
  );

  @override
  List<Object?> get props => [
    id,
    kind,
    message,
    name,
    contact,
    locale,
    status,
    createdAt,
  ];
}
