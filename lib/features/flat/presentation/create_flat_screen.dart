import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/flat_models.dart';
import 'flat_providers.dart';

class CreateFlatScreen extends ConsumerStatefulWidget {
  const CreateFlatScreen({super.key});

  @override
  ConsumerState<CreateFlatScreen> createState() => _CreateFlatScreenState();
}

class _CreateFlatScreenState extends ConsumerState<CreateFlatScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final created = await ref.read(flatControllerProvider.notifier).createFlat(
          name: _nameController.text,
          description: _descriptionController.text,
        );
    if (!mounted || created == null) return;
    context.go('/flats/${created.id}/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    final actionState = ref.watch(flatControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Create Flat')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Flat Name',
                  hintText: 'e.g., Koramangala 4B',
                ),
                validator: FlatValidators.validateFlatName,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  hintText: 'Shared apartment details',
                ),
                maxLines: 2,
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
                    : const Text('Create Flat'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
