import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  final String message;

  const Failure(this.message);

  @override
  List<Object> get props => [message];
}

class ServerFailure extends Failure {
  const ServerFailure([super.message = "An Error Occurred With The Server"]);
}

class CacheFailure extends Failure {
  const CacheFailure([super.message = "An Error Occurred With Local Storage"]);
}

class InvalidDataFailure extends Failure {
  const InvalidDataFailure([super.message = "Invalid Data Provided"]);
}
