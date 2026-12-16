import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:joby/core/di/dependency_injection.dart';
import 'package:joby/core/errors/error_handler.dart';
import 'package:joby/features/users/points/data/repos/points_repo.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'store_repo.dart';

class StoreRepoImpl implements StoreRepo {
  final SupabaseClient supabaseClient;
  final PointsRepo pointsRepo;

  StoreRepoImpl({
    required this.supabaseClient,
    required this.pointsRepo,
  });

  static const String _buddyEnabledKey = 'joby_buddy_enabled';

  final StreamController<List<String>> _activePetsController =
      StreamController<List<String>>.broadcast();
  List<String> _cachedActivePets = const [];

  final StreamController<bool> _buddyEnabledController =
      StreamController<bool>.broadcast();
  bool _cachedBuddyEnabled = true;

  SharedPreferences get _prefs => getIt<SharedPreferences>();

  @override
  Stream<List<String>> get activePetsStream => _activePetsController.stream;

  @override
  List<String> get currentActivePets => _cachedActivePets;

  @override
  Stream<bool> get buddyEnabledStream => _buddyEnabledController.stream;

  @override
  bool get currentBuddyEnabled => _cachedBuddyEnabled;

  void _emitActivePets(List<String> pets) {
    _cachedActivePets = List.unmodifiable(pets);
    if (!_activePetsController.isClosed) {
      _activePetsController.add(_cachedActivePets);
    }
  }

  void _emitBuddyEnabled(bool enabled) {
    _cachedBuddyEnabled = enabled;
    if (!_buddyEnabledController.isClosed) {
      _buddyEnabledController.add(enabled);
    }
  }

  List<String> _parseStringList(dynamic raw) {
    if (raw is List) {
      return raw.map((e) => e.toString()).toList();
    }
    return [];
  }

  @override
  Future<Either<String, StoreSnapshot>> fetchStoreSnapshot() async {
    try {
      final userId = supabaseClient.auth.currentUser?.id;
      if (userId == null) return const Left("User is not authenticated");

      final data = await supabaseClient
          .from("seekers")
          .select("total_points, profile_crowns, unlocked_pets, active_pets")
          .eq("id", userId)
          .single();

      final totalPoints = (data["total_points"] as num?)?.toInt() ?? 0;
      final crowns = (data["profile_crowns"] as num?)?.toInt() ?? 0;
      final unlocked = _parseStringList(data["unlocked_pets"]);
      final active = _parseStringList(data["active_pets"]).take(2).toList();

      // Strict exclusivity: if any pets are active, JOBY Buddy must be off.
      bool buddyEnabled = _prefs.getBool(_buddyEnabledKey) ?? true;
      if (active.isNotEmpty && buddyEnabled) {
        buddyEnabled = false;
        await _prefs.setBool(_buddyEnabledKey, false);
      }

      pointsRepo.updatePointsCache(totalPoints);
      _emitActivePets(active);
      _emitBuddyEnabled(buddyEnabled);

      return Right(
        StoreSnapshot(
          totalPoints: totalPoints,
          profileCrowns: crowns,
          unlockedPets: unlocked,
          activePets: active,
          isBuddyEnabled: buddyEnabled,
        ),
      );
    } catch (e) {
      return Left(ErrorHandler.handleError(e));
    }
  }

  @override
  Future<Either<String, StoreSnapshot>> mintCrown() async {
    try {
      final userId = supabaseClient.auth.currentUser?.id;
      if (userId == null) return const Left("User is not authenticated");

      final current = await fetchStoreSnapshot();
      return await current.fold(
        (err) async => Left(err),
        (snap) async {
          if (snap.totalPoints < 100) {
            return const Left("You need at least 100 Points to mint a Crown");
          }

          final newPoints = snap.totalPoints - 100;
          final newCrowns = snap.profileCrowns + 1;

          await supabaseClient
              .from("seekers")
              .update({
                "total_points": newPoints,
                "profile_crowns": newCrowns,
              })
              .eq("id", userId);

          pointsRepo.updatePointsCache(newPoints);

          return Right(
            StoreSnapshot(
              totalPoints: newPoints,
              profileCrowns: newCrowns,
              unlockedPets: snap.unlockedPets,
              activePets: snap.activePets,
              isBuddyEnabled: snap.isBuddyEnabled,
            ),
          );
        },
      );
    } catch (e) {
      return Left(ErrorHandler.handleError(e));
    }
  }

  @override
  Future<Either<String, StoreSnapshot>> buyPet(String petId, int price) async {
    try {
      final userId = supabaseClient.auth.currentUser?.id;
      if (userId == null) return const Left("User is not authenticated");

      final current = await fetchStoreSnapshot();
      return await current.fold(
        (err) async => Left(err),
        (snap) async {
          if (snap.unlockedPets.contains(petId)) {
            return Right(snap);
          }
          if (snap.totalPoints < price) {
            return Left("You need $price Points to unlock this pet");
          }

          final newPoints = snap.totalPoints - price;
          final updatedUnlocked = [...snap.unlockedPets, petId];

          await supabaseClient
              .from("seekers")
              .update({
                "total_points": newPoints,
                "unlocked_pets": updatedUnlocked,
              })
              .eq("id", userId);

          pointsRepo.updatePointsCache(newPoints);

          return Right(
            StoreSnapshot(
              totalPoints: newPoints,
              profileCrowns: snap.profileCrowns,
              unlockedPets: updatedUnlocked,
              activePets: snap.activePets,
              isBuddyEnabled: snap.isBuddyEnabled,
            ),
          );
        },
      );
    } catch (e) {
      return Left(ErrorHandler.handleError(e));
    }
  }

  @override
  Future<Either<String, StoreSnapshot>> toggleEquipPet(String petId) async {
    try {
      final userId = supabaseClient.auth.currentUser?.id;
      if (userId == null) return const Left("User is not authenticated");

      final current = await fetchStoreSnapshot();
      return await current.fold(
        (err) async => Left(err),
        (snap) async {
          if (!snap.unlockedPets.contains(petId)) {
            return const Left("Unlock this pet first");
          }

          final updatedActive = List<String>.from(snap.activePets);
          bool buddyEnabled = snap.isBuddyEnabled;

          if (updatedActive.contains(petId)) {
            updatedActive.remove(petId);
          } else {
            if (updatedActive.length >= 2) {
              return const Left("Maximum 2 active pets allowed at once");
            }
            updatedActive.add(petId);
            // Auto-disable JOBY Buddy when equipping a Pixel Pet
            if (buddyEnabled) {
              buddyEnabled = false;
              await _prefs.setBool(_buddyEnabledKey, false);
              _emitBuddyEnabled(false);
            }
          }

          await supabaseClient
              .from("seekers")
              .update({"active_pets": updatedActive})
              .eq("id", userId);

          _emitActivePets(updatedActive);

          return Right(
            StoreSnapshot(
              totalPoints: snap.totalPoints,
              profileCrowns: snap.profileCrowns,
              unlockedPets: snap.unlockedPets,
              activePets: updatedActive,
              isBuddyEnabled: buddyEnabled,
            ),
          );
        },
      );
    } catch (e) {
      return Left(ErrorHandler.handleError(e));
    }
  }

  @override
  Future<Either<String, StoreSnapshot>> toggleBuddy(bool enabled) async {
    try {
      final userId = supabaseClient.auth.currentUser?.id;
      if (userId == null) return const Left("User is not authenticated");

      final current = await fetchStoreSnapshot();
      return await current.fold(
        (err) async => Left(err),
        (snap) async {
          List<String> updatedActive = List<String>.from(snap.activePets);

          if (enabled && updatedActive.isNotEmpty) {
            // Auto-deactivate all Pixel Pets when enabling JOBY Buddy solo
            updatedActive = [];
            await supabaseClient
                .from("seekers")
                .update({"active_pets": updatedActive})
                .eq("id", userId);
            _emitActivePets(updatedActive);
          }

          await _prefs.setBool(_buddyEnabledKey, enabled);
          _emitBuddyEnabled(enabled);

          return Right(
            StoreSnapshot(
              totalPoints: snap.totalPoints,
              profileCrowns: snap.profileCrowns,
              unlockedPets: snap.unlockedPets,
              activePets: updatedActive,
              isBuddyEnabled: enabled,
            ),
          );
        },
      );
    } catch (e) {
      return Left(ErrorHandler.handleError(e));
    }
  }
}
