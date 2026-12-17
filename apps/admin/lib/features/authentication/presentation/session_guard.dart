import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/app_failure.dart';
import '../../../core/routing/app_routes.dart';
import 'auth_cubit.dart';

/// Signs out after a period without pointer or keyboard activity, so an
/// unattended screen does not stay open. The server expires sessions too.
class SessionGuard extends StatefulWidget {
  const SessionGuard({
    super.key,
    required this.navigatorKey,
    required this.child,
    this.timeout = const Duration(minutes: 30),
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;
  final Duration timeout;

  @override
  State<SessionGuard> createState() => _SessionGuardState();
}

class _SessionGuardState extends State<SessionGuard> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    _restart();
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _timer?.cancel();
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    _restart();
    return false;
  }

  void _restart() {
    _timer?.cancel();
    if (context.read<AuthCubit>().state.user != null) {
      _timer = Timer(widget.timeout, _expire);
    }
  }

  Future<void> _expire() async {
    await context.read<AuthCubit>().signOut();
    await _toSignIn();
  }

  Future<void> _toSignIn() async {
    await widget.navigatorKey.currentState?.pushNamedAndRemoveUntil(
      AppRoutes.signIn,
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      listener: (context, state) {
        _restart();
        // The server refused the session while a screen was open.
        if (state.error == FailureCode.sessionExpired) _toSignIn();
      },
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _restart(),
        onPointerSignal: (_) => _restart(),
        child: widget.child,
      ),
    );
  }
}
