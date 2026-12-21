import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:joby/core/helpers/app_logger.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ErrorHandler {
  static bool isBannedAuthError(dynamic error) {
    if (error is! AuthException) return false;
    final msg = error.message.toLowerCase();
    final code = (error.code ?? '').toLowerCase();
    return msg.contains('banned') ||
        msg.contains('suspended') ||
        code == 'user_banned';
  }

  /// Converts any given exception into a user friendly string message
  /// Every error is also logged (with its real details) to the Debug Console
  static String handleError(dynamic error, [StackTrace? stackTrace]) {
    _logError(error, stackTrace ?? StackTrace.current);

    if (error == null) {
      return "An Unexpected Error Occurred";
    }

    // 1. Handle Supabase Auth Exceptions
    if (error is AuthException) {
      final msg = error.message.toLowerCase();
      if (isBannedAuthError(error)) {
        return "Your account has been suspended by the administrator.";
      }
      switch (msg) {
        case "invalid login credentials":
          return "Invalid Email Or Password";
        case "user already registered":
          return "An Account With This Email Already Exists";
        case "email rate limit exceeded":
          return "Too Many Requests";
        default:
          // In debug builds show the real reason from Supabase
          // (e.g. "Unacceptable audience in id_token", nonce mismatch...).
          return kDebugMode ? error.message : "Authentication Failed";
      }
    }

    // 2. Handle Supabase Database Exceptions (Postgrest)
    if (error is PostgrestException) {
      if (error.message.contains("duplicate key value")) {
        return "The Information You Entered Already Exists";
      } else if (error.code == "23503") {
        // Foreign key violation
        return "Invalid Reference, The Selected Item Does Not Exist";
      } else if (error.code == "PGRST116") {
        return "Requested Data Was Not Found";
      }
      return "Failed To Load Data";
    }

    // 3. Handle Supabase Storage Exceptions
    if (error is StorageException) {
      if (error.message.contains("The resource was not found")) {
        return "The Requested File Could Not Be Found";
      } else if (error.statusCode == "413") {
        return "The File Size Is Too Large";
      }
      return "A problem Occurred With File Storage";
    }

    // 4. Handle Common Network & Base Exceptions
    if (error is SocketException) {
      return "No Internet Connection, Please Check Your Network";
    }

    if (error is TimeoutException) {
      return "The Connection Timed Out";
    }

    // 5. Generic Error handling
    return "An Unexpected Error Occurred";
  }

  static void _logError(dynamic error, StackTrace stackTrace) {
    if (error is AuthException) {
      AppLogger.error(
        "ERROR",
        "AuthException: message=\"${error.message}\" statusCode=${error.statusCode} code=${error.code}",
        error,
        stackTrace,
      );
    } else if (error is PostgrestException) {
      AppLogger.error(
        "ERROR",
        "PostgrestException: message=\"${error.message}\" code=${error.code} details=${error.details} hint=${error.hint}",
        error,
        stackTrace,
      );
    } else if (error is StorageException) {
      AppLogger.error(
        "ERROR",
        "StorageException: message=\"${error.message}\" statusCode=${error.statusCode}",
        error,
        stackTrace,
      );
    } else {
      AppLogger.error("ERROR", "${error.runtimeType}", error, stackTrace);
    }
  }
}
