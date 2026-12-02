import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/flat_models.dart';
import 'flat_providers.dart';

class JoinFlatScreen extends ConsumerStatefulWidget {
  const JoinFlatScreen({super.key});

  @override
  ConsumerState<JoinFlatScreen> createState() => _JoinFlatScreenState();
}

class _JoinFlatScreenState extends ConsumerState<JoinFlatScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final joined = await ref
        .read(flatControllerProvider.notifier)
        .joinFlatWithInvite(_codeController.text);
    if (!mounted || joined == null) return;
    context.go('/flats/${joined.flatId}/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    final actionState = ref.watch(flatControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Join Flat')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Enter the invite code shared by your flat owner or admin.',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _codeController,
                decoration: const InputDecoration(
                  labelText: 'Invite Code',
                  hintText: 'e.g., A1B2C3D4E5F67890',
                ),
                textCapitalization: TextCapitalization.characters,
                validator: FlatValidators.validateInviteCode,
              ),
              if (actionState.failure != null) ...[
                const SizedBox(height: 16),
                Text(
                  actionState.failure!.userMessage,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: actionState.isLoading ? null : _submit,
                child: actionState.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Join Flat'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
