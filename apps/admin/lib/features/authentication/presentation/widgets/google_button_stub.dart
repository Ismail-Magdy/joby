import 'package:flutter/material.dart';

class GoogleSignInButton extends StatelessWidget {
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
  Widget build(BuildContext context) => const SizedBox.shrink();
}
