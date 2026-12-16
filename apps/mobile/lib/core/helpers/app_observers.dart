import "package:flutter/material.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:joby/core/helpers/app_logger.dart";

/// Logs the lifecycle and every state change of every Bloc / Cubit.
class AppBlocObserver extends BlocObserver {
  @override
  void onCreate(BlocBase bloc) {
    super.onCreate(bloc);
    AppLogger.info("BLOC", "Created ${bloc.runtimeType}");
  }

  @override
  void onEvent(Bloc bloc, Object? event) {
    super.onEvent(bloc, event);
    AppLogger.info("BLOC", "${bloc.runtimeType} ← event ${event.runtimeType}");
  }

  @override
  void onChange(BlocBase bloc, Change change) {
    super.onChange(bloc, change);
    AppLogger.info(
      "BLOC",
      "${bloc.runtimeType}: ${change.currentState.runtimeType} → ${_describe(change.nextState)}",
    );
  }

  @override
  void onError(BlocBase bloc, Object error, StackTrace stackTrace) {
    AppLogger.error("BLOC", "Error in ${bloc.runtimeType}", error, stackTrace);
    super.onError(bloc, error, stackTrace);
  }

  @override
  void onClose(BlocBase bloc) {
    super.onClose(bloc);
    AppLogger.info("BLOC", "Closed ${bloc.runtimeType}");
  }

  /// Shows a `message` field when the state has one (e.g. error states),
  /// otherwise just the state type. Avoids dumping whole objects.
  String _describe(Object? state) {
    final type = state.runtimeType.toString();
    try {
      final message = (state as dynamic).message;
      if (message is String) return '$type("$message")';
    } catch (_) {}
    return type;
  }
}

/// Logs every navigation action (push / pop / replace / remove).
class AppRouteObserver extends NavigatorObserver {
  String _name(Route<dynamic>? route) =>
      route?.settings.name ?? route?.runtimeType.toString() ?? "none";

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    AppLogger.info(
      "NAV",
      "PUSH ${_name(route)} (from ${_name(previousRoute)})",
    );
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    AppLogger.info(
      "NAV",
      "POP ${_name(route)} (back to ${_name(previousRoute)})",
    );
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    AppLogger.info("NAV", "REPLACE ${_name(oldRoute)} → ${_name(newRoute)}");
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    AppLogger.info("NAV", "REMOVE ${_name(route)}");
  }
}
