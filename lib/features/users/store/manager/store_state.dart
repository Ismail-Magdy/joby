import 'package:joby/features/users/store/data/repos/store_repo.dart';

abstract class StoreState {}

class StoreInitial extends StoreState {}

class StoreLoading extends StoreState {}

class StoreLoaded extends StoreState {
  final StoreSnapshot snapshot;
  final bool isActionBusy;
  final String? actionMessage;
  final bool isError;
  final bool shouldCelebrate;

  StoreLoaded({
    required this.snapshot,
    this.isActionBusy = false,
    this.actionMessage,
    this.isError = false,
    this.shouldCelebrate = false,
  });

  StoreLoaded copyWith({
    StoreSnapshot? snapshot,
    bool? isActionBusy,
    String? actionMessage,
    bool? isError,
    bool? shouldCelebrate,
  }) {
    return StoreLoaded(
      snapshot: snapshot ?? this.snapshot,
      isActionBusy: isActionBusy ?? this.isActionBusy,
      actionMessage: actionMessage,
      isError: isError ?? false,
      shouldCelebrate: shouldCelebrate ?? false,
    );
  }
}

class StoreError extends StoreState {
  final String message;
  StoreError(this.message);
}
