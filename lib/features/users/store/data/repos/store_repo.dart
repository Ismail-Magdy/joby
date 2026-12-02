import 'package:dartz/dartz.dart';

class StoreSnapshot {
  final int totalPoints;
  final int profileCrowns;
  final List<String> unlockedPets;
  final List<String> activePets;

  const StoreSnapshot({
    required this.totalPoints,
    required this.profileCrowns,
    required this.unlockedPets,
    required this.activePets,
  });
}

abstract class StoreRepo {
  Stream<List<String>> get activePetsStream;
  List<String> get currentActivePets;

  Future<Either<String, StoreSnapshot>> fetchStoreSnapshot();
  Future<Either<String, StoreSnapshot>> mintCrown();
  Future<Either<String, StoreSnapshot>> buyPet(String petId, int price);
  Future<Either<String, StoreSnapshot>> toggleEquipPet(String petId);
}
