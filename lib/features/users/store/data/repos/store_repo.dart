import 'package:dartz/dartz.dart';

class StoreSnapshot {
  final int totalPoints;
  final int profileCrowns;
  final List<String> unlockedPets;
  final List<String> activePets;
  final bool isBuddyEnabled;

  const StoreSnapshot({
    required this.totalPoints,
    required this.profileCrowns,
    required this.unlockedPets,
    required this.activePets,
    this.isBuddyEnabled = true,
  });
}

abstract class StoreRepo {
  Stream<List<String>> get activePetsStream;
  List<String> get currentActivePets;

  Stream<bool> get buddyEnabledStream;
  bool get currentBuddyEnabled;

  Future<Either<String, StoreSnapshot>> fetchStoreSnapshot();
  Future<Either<String, StoreSnapshot>> mintCrown();
  Future<Either<String, StoreSnapshot>> buyPet(String petId, int price);
  Future<Either<String, StoreSnapshot>> toggleEquipPet(String petId);
  Future<Either<String, StoreSnapshot>> toggleBuddy(bool enabled);
}
