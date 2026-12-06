import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../wallet/presentation/utils/format.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';

/// Sign in / signed in status for the connected wallet.
class AuthCard extends StatelessWidget {
  const AuthCard({super.key, required this.address, required this.chainId});

  final String address;
  final int chainId;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            final bloc = context.read<AuthBloc>();
            return switch (state) {
              AuthSigningIn() => const Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text('Approve the signature in your wallet…'),
                  ),
                ],
              ),
              // A saved login for a different wallet does not count.
              AuthSignedIn(:final session) when session.belongsTo(address) =>
                Row(
                  children: [
                    const Icon(Icons.verified_user_outlined),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Signed in as ${shortAddress(session.address)}',
                      ),
                    ),
                    TextButton(
                      onPressed: () => bloc.add(const AuthSignOutRequested()),
                      child: const Text('Sign out'),
                    ),
                  ],
                ),
              _ => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (state is AuthError) ...[
                    Text(
                      state.failure.message,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  FilledButton(
                    onPressed: () => bloc.add(
                      AuthSignInRequested(address: address, chainId: chainId),
                    ),
                    child: const Text('Sign in with Ethereum'),
                  ),
                ],
              ),
            };
          },
        ),
      ),
    );
  }
}
