import 'package:equatable/equatable.dart';

/// An administrator. All administrators have the same permissions.
class AdminUser extends Equatable {
  const AdminUser({
    required this.id,
    required this.name,
    required this.email,
    required this.addedAt,
    this.invited = false,
  });

  final String id;
  final String name;
  final String email;
  final DateTime addedAt;

  /// Invited administrators have not signed in yet.
  final bool invited;

  @override
  List<Object?> get props => [id, name, email, addedAt, invited];
}
