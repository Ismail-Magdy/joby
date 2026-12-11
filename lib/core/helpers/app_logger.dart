import "package:flutter/foundation.dart";

/// Central debug logger. Everything is printed to the Debug Console in
/// debug builds only, with a timestamp and a tag so you can filter, e.g.
/// search for `[AUTH]`, `[BLOC]`, `[NAV]`, `[ERROR]`.
///
/// Never pass passwords, tokens or API keys to this logger.
class AppLogger {
  AppLogger._();

  static void info(String tag, String message) => _log("ℹ️", tag, message);

  static void success(String tag, String message) => _log("✅", tag, message);

  static void warning(String tag, String message) => _log("⚠️", tag, message);

  static void error(
    String tag,
    String message, [
    Object? error,
    StackTrace? stackTrace,
  ]) {
    _log("❌", tag, message);
    if (!kDebugMode) return;
    if (error != null) {
      debugPrint("    ↳ ${error.runtimeType}: $error");
    }
    if (stackTrace != null) {
      // Keep the console readable: only the top frames.
      final frames = stackTrace.toString().split("\n").take(8).join("\n    ");
      debugPrint("    $frames");
    }
  }

  static void _log(String icon, String tag, String message) {
    if (!kDebugMode) return;
    final now = DateTime.now();
    final time =
        "${_two(now.hour)}:${_two(now.minute)}:${_two(now.second)}.${now.millisecond.toString().padLeft(3, "0")}";
    debugPrint("$time $icon [$tag] $message");
  }

  static String _two(int n) => n.toString().padLeft(2, "0");
}
