import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:joby/features/users/home/manager/user_home_cubit.dart';
import 'package:joby/features/users/points/data/repos/points_repo.dart';
import 'package:joby/features/users/store/data/models/pixel_pet_model.dart';
import 'package:joby/features/users/store/data/repos/store_repo.dart';
import 'store_state.dart';

class StoreCubit extends Cubit<StoreState> {
  final StoreRepo storeRepo;
  final PointsRepo pointsRepo;
  StreamSubscription<int>? _pointsSub;

  StoreCubit({
    required this.storeRepo,
    required this.pointsRepo,
  }) : super(StoreInitial()) {
    _pointsSub = pointsRepo.pointsStream.listen(_onPointsChanged);
  }

  void _onPointsChanged(int newPoints) {
    if (isClosed) return;
    final current = state;
    if (current is StoreLoaded && current.snapshot.totalPoints != newPoints) {
      emit(
        current.copyWith(
          snapshot: StoreSnapshot(
            totalPoints: newPoints,
            profileCrowns: current.snapshot.profileCrowns,
            unlockedPets: current.snapshot.unlockedPets,
            activePets: current.snapshot.activePets,
            isBuddyEnabled: current.snapshot.isBuddyEnabled,
          ),
        ),
      );
    }
  }

  Future<void> loadStore() async {
    emit(StoreLoading());
    final result = await storeRepo.fetchStoreSnapshot();
    result.fold(
      (err) => emit(StoreError(err)),
      (snap) => emit(StoreLoaded(snapshot: snap)),
    );
  }

  Future<void> mintCrown({UserHomeCubit? userHomeCubit}) async {
    final current = state;
    if (current is! StoreLoaded || current.isActionBusy) return;

    emit(current.copyWith(isActionBusy: true));
    final result = await storeRepo.mintCrown();

    await result.fold(
      (err) async {
        emit(
          current.copyWith(
            isActionBusy: false,
            actionMessage: err,
            isError: true,
          ),
        );
      },
      (snap) async {
        emit(
          StoreLoaded(
            snapshot: snap,
            shouldCelebrate: true,
          ),
        );
        await userHomeCubit?.getUserData();
      },
    );
  }

  Future<void> buyPet(
    PixelPetModel pet, {
    UserHomeCubit? userHomeCubit,
  }) async {
    final current = state;
    if (current is! StoreLoaded || current.isActionBusy) return;

    emit(current.copyWith(isActionBusy: true));
    final result = await storeRepo.buyPet(pet.id, pet.price);

    await result.fold(
      (err) async {
        emit(
          current.copyWith(
            isActionBusy: false,
            actionMessage: err,
            isError: true,
          ),
        );
      },
      (snap) async {
        emit(
          StoreLoaded(
            snapshot: snap,
            shouldCelebrate: true,
          ),
        );
        await userHomeCubit?.getUserData();
      },
    );
  }

  Future<void> toggleEquipPet(
    PixelPetModel pet, {
    UserHomeCubit? userHomeCubit,
  }) async {
    final current = state;
    if (current is! StoreLoaded || current.isActionBusy) return;

    final wasActive = current.snapshot.activePets.contains(pet.id);
    emit(current.copyWith(isActionBusy: true));
    final result = await storeRepo.toggleEquipPet(pet.id);

    await result.fold(
      (err) async {
        emit(
          current.copyWith(
            isActionBusy: false,
            actionMessage: err,
            isError: true,
          ),
        );
      },
      (snap) async {
        // Confetti only when equipping, silent when unequipping
        emit(
          StoreLoaded(
            snapshot: snap,
            shouldCelebrate: !wasActive,
          ),
        );
        await userHomeCubit?.getUserData();
      },
    );
  }

  Future<void> toggleBuddy(
    bool enabled, {
    UserHomeCubit? userHomeCubit,
  }) async {
    final current = state;
    if (current is! StoreLoaded || current.isActionBusy) return;

    emit(current.copyWith(isActionBusy: true));
    final result = await storeRepo.toggleBuddy(enabled);

    await result.fold(
      (err) async {
        emit(
          current.copyWith(
            isActionBusy: false,
            actionMessage: err,
            isError: true,
          ),
        );
      },
      (snap) async {
        // Confetti only when enabling JOBY Buddy, silent when disabling
        emit(
          StoreLoaded(
            snapshot: snap,
            shouldCelebrate: enabled,
          ),
        );
        await userHomeCubit?.getUserData();
      },
    );
  }

  @override
  Future<void> close() {
    _pointsSub?.cancel();
    return super.close();
  }
}
