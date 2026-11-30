import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:myportofolio_mobile/screens/login_screen.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';

Future<bool> ensureLoggedIn(BuildContext context) async {
  final authState = context.read<AuthState>();

  if (authState.isLoggedIn) {
    return true;
  }

  final result = await Navigator.push<bool>(
    context,
    MaterialPageRoute(builder: (context) => const LoginScreen()),
  );

  return result == true && authState.isLoggedIn;
}

class AuthGuard extends StatelessWidget {
  const AuthGuard({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthState>();

    if (authState.isLoggedIn) {
      return child;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Authentication Required')),
      body: Center(
        child: ElevatedButton(
          onPressed: () async {
            await ensureLoggedIn(context);
          },
          child: const Text('Login'),
        ),
      ),
    );
  }
}
