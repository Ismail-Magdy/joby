import "dart:convert";
import "dart:math";

import "package:crypto/crypto.dart";
import "package:dartz/dartz.dart";
import "package:flutter/foundation.dart";
import "package:joby/core/helpers/app_logger.dart";
import "package:joby/core/di/dependency_injection.dart";
import "package:joby/features/users/notification/services/local_notification_service.dart";
import "package:supabase_flutter/supabase_flutter.dart";
import "package:google_sign_in/google_sign_in.dart";
import "../models/auth_credentials.dart";
import "../models/user_model.dart";
import "auth_repo.dart";
import "../../../../../core/errors/error_handler.dart";

class AuthRepoImpl implements AuthRepo {
  final SupabaseClient supabaseClient;

  final String webClientId =
      "202946347612-djmbpgh2k3tv7gd586ucauco7tbi0vfs.apps.googleusercontent.com";
  final String iosClientId =
      "202946347612-60847ll616ifkjjh34l0ujbe5hers2u8.apps.googleusercontent.com";

  GoogleSignIn get _googleSignIn => GoogleSignIn.instance;

  /// GoogleSignIn.instance.initialize() must run exactly once per app run.
  static Future<void>? _googleInitFuture;

  /// Raw nonce sent to Supabase. Google receives its SHA-256 hash and puts
  /// it inside the ID token; Supabase hashes this raw value and compares.
  static late String _rawNonce;

  AuthRepoImpl({required this.supabaseClient});

  @override
  Future<Either<String, UserModel>> signUpWithEmail(
    AuthCredentials credentials,
  ) async {
    AppLogger.info("AUTH", "Email sign-up started (${credentials.email})");
    try {
      final response = await supabaseClient.auth.signUp(
        email: credentials.email,
        password: credentials.password,
        data: {"name": credentials.name},
      );

      if (response.user != null) {
        if (response.user!.identities != null &&
            response.user!.identities!.isEmpty) {
          AppLogger.warning("AUTH", "Sign-up: email already registered");
          return const Left("An Account With This Email Already Exists");
        }
        AppLogger.success("AUTH", "Email sign-up OK, verification required");
        return Right(UserModel.fromSupabase(response.user!));
      } else {
        return const Left("Sign Up Failed");
      }
    } catch (error, stackTrace) {
      if (ErrorHandler.isBannedAuthError(error)) {
        try {
          await supabaseClient.auth.signOut();
        } catch (_) {}
      }
      return Left(ErrorHandler.handleError(error, stackTrace));
    }
  }

  @override
  Future<Either<String, UserModel>> signInWithEmail(
    AuthCredentials credentials,
  ) async {
    AppLogger.info("AUTH", "Email sign-in started (${credentials.email})");
    try {
      final response = await supabaseClient.auth.signInWithPassword(
        email: credentials.email,
        password: credentials.password,
      );

      if (response.user != null) {
        AppLogger.success(
          "AUTH",
          "Email sign-in OK (userId=${response.user!.id})",
        );
        return Right(UserModel.fromSupabase(response.user!));
      } else {
        return const Left("Sign In Failed");
      }
    } catch (error, stackTrace) {
      if (ErrorHandler.isBannedAuthError(error)) {
        try {
          await supabaseClient.auth.signOut();
        } catch (_) {}
      }
      return Left(ErrorHandler.handleError(error, stackTrace));
    }
  }

  @override
  Future<Either<String, UserModel>> signInWithGoogleQuick() =>
      _signInWithGoogle(chooseAccount: false);

  @override
  Future<Either<String, UserModel>> signInWithGoogleChooseAccount() =>
      _signInWithGoogle(chooseAccount: true);

  Future<void> _ensureGoogleInitialized() {
    return _googleInitFuture ??= () async {
      try {
        _rawNonce = _generateNonce();
        final hashedNonce = sha256.convert(utf8.encode(_rawNonce)).toString();
        final isApple =
            defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS;
        await _googleSignIn.initialize(
          // The iOS client ID is only meaningful on Apple platforms.
          clientId: isApple ? iosClientId : null,
          serverClientId: webClientId,
          nonce: hashedNonce,
        );
        AppLogger.info("AUTH", "Google Sign-In initialized (with nonce)");
      } catch (_) {
        _googleInitFuture = null; // allow a retry on the next attempt
        rethrow;
      }
    }();
  }

  String _generateNonce([int length = 32]) {
    const charset =
        "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-._";
    final random = Random.secure();
    return List.generate(
      length,
      (_) => charset[random.nextInt(charset.length)],
    ).join();
  }

  Future<Either<String, UserModel>> _signInWithGoogle({
    required bool chooseAccount,
  }) async {
    AppLogger.info(
      "AUTH",
      "Google sign-in started (platform=${defaultTargetPlatform.name}, chooseAccount=$chooseAccount)",
    );
    try {
      await _ensureGoogleInitialized();

      if (chooseAccount) {
        // disconnect() can fail when nobody is signed in, that's fine here.
        try {
          await _googleSignIn.disconnect();
        } catch (_) {}
      }

      AppLogger.info("AUTH", "Opening Google account picker...");
      final googleUser = await _googleSignIn.authenticate();
      AppLogger.info("AUTH", "Google account selected: ${googleUser.email}");

      final idToken = googleUser.authentication.idToken;

      // Access token is optional for Supabase, but send it when available.
      const scopes = ["email", "profile"];
      String? accessToken;
      try {
        final authorization =
            await googleUser.authorizationClient.authorizationForScopes(
              scopes,
            ) ??
            await googleUser.authorizationClient.authorizeScopes(scopes);
        accessToken = authorization.accessToken;
      } catch (error) {
        AppLogger.warning("AUTH", "Could not get Google access token: $error");
      }

      AppLogger.info(
        "AUTH",
        "Google tokens received: idToken=${idToken != null}, accessToken=${accessToken != null}",
      );

      if (idToken == null) {
        // Happens when serverClientId (Web client ID) is wrong / missing.
        AppLogger.error(
          "AUTH",
          "Google returned no idToken, check that serverClientId is the "
              "Web client ID of the same Google Cloud project",
        );
        return const Left("Google Sign In Failed, Missing ID Token");
      }

      AppLogger.info("AUTH", "Sending Google idToken + nonce to Supabase...");
      final response = await supabaseClient.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
        nonce: _rawNonce,
      );

      if (response.user != null) {
        AppLogger.success(
          "AUTH",
          "Supabase Google sign-in OK (userId=${response.user!.id})",
        );
        return Right(UserModel.fromSupabase(response.user!));
      } else {
        AppLogger.error("AUTH", "Supabase returned no user for Google sign-in");
        return const Left("Google Sign In Failed");
      }
    } on GoogleSignInException catch (error, stackTrace) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        AppLogger.warning("AUTH", "Google sign-in canceled by user");
        return const Left("Google Sign In Was Canceled");
      }
      AppLogger.error(
        "AUTH",
        "Google SDK error: code=${error.code.name} description=${error.description} details=${error.details}",
        error,
        stackTrace,
      );
      if (error.code == GoogleSignInExceptionCode.clientConfigurationError ||
          error.code == GoogleSignInExceptionCode.providerConfigurationError) {
        AppLogger.error(
          "AUTH",
          "Google config problem: on Android add this app's SHA-1 for "
              "com.ismail.joby in Firebase project 202946347612 and "
              "re-download google-services.json",
        );
      }
      return Left(
        kDebugMode
            ? "Google Sign In Failed (${error.code.name}): ${error.description}"
            : "Google Sign In Failed",
      );
    } catch (error, stackTrace) {
      // ErrorHandler logs the full error details.
      if (ErrorHandler.isBannedAuthError(error)) {
        try {
          await supabaseClient.auth.signOut();
        } catch (_) {}
      }
      return Left(ErrorHandler.handleError(error, stackTrace));
    }
  }

  @override
  Future<void> signOut() async {
    AppLogger.info("AUTH", "Signing out...");
    await getIt<LocalNotificationService>().cancelAllNotifications();
    await supabaseClient.auth.signOut();

    // These can fail if the user never signed in with Google, ignore that.
    try {
      await _ensureGoogleInitialized();
      await _googleSignIn.signOut();
      await _googleSignIn.disconnect();
    } catch (error) {
      AppLogger.warning("AUTH", "Google sign-out skipped: $error");
    }
    AppLogger.success("AUTH", "Signed out");
  }

  @override
  Future<String> getUserRole() async {
    try {
      final userId = supabaseClient.auth.currentUser?.id;
      if (userId == null) return "none";

      final seekerData = await supabaseClient
          .from("seekers")
          .select("id")
          .eq("id", userId)
          .maybeSingle();

      if (seekerData != null) {
        AppLogger.info("AUTH", "User role resolved: seeker");
        return "seeker";
      }

      final managerData = await supabaseClient
          .from("companies")
          .select("id")
          .eq("id", userId)
          .maybeSingle();

      if (managerData != null) {
        AppLogger.info("AUTH", "User role resolved: company");
        return "company";
      }

      AppLogger.info("AUTH", "User role resolved: none (new user)");
      return "none";
    } catch (error, stackTrace) {
      AppLogger.error("AUTH", "Failed to resolve user role", error, stackTrace);
      return "none";
    }
  }
}
