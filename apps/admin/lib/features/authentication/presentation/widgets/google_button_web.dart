import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_web/web_only.dart' as web;

/// The "Sign in with Google" button. It only proves who the person is; the API
/// decides whether that person is an administrator.
class GoogleSignInButton extends StatefulWidget {
  const GoogleSignInButton({
    super.key,
    required this.clientId,
    required this.onIdToken,
    required this.onError,
  });

  final String clientId;
  final ValueChanged<String> onIdToken;
  final VoidCallback onError;

  @override
  State<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<GoogleSignInButton> {
  /// The plugin must be initialised exactly once.
  static Future<void>? _initialised;

  StreamSubscription<GoogleSignInAuthenticationEvent>? _events;
  late final Future<void> _ready = _start();

  Future<void> _start() async {
    await (_initialised ??= GoogleSignIn.instance.initialize(
      clientId: widget.clientId,
    ));
    if (!mounted) return;
    _events = GoogleSignIn.instance.authenticationEvents.listen(
      _onEvent,
      onError: (Object _) => widget.onError(),
    );
  }

  void _onEvent(GoogleSignInAuthenticationEvent event) {
    if (event case GoogleSignInAuthenticationEventSignIn(:final user)) {
      final token = user.authentication.idToken;
      if (token != null) widget.onIdToken(token);
      // Our session is separate, and another account can be chosen next time.
      unawaited(GoogleSignIn.instance.signOut());
    }
  }

  @override
  void dispose() {
    _events?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: FutureBuilder<void>(
        future: _ready,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done ||
              snapshot.hasError) {
            return const SizedBox.shrink();
          }
          return Center(child: web.renderButton());
        },
      ),
    );
  }
}
