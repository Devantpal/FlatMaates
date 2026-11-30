import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/widgets/flatmaates_logo.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../flat/domain/flat_models.dart';
import '../../flat/presentation/flat_providers.dart';
import 'flat_dashboard_providers.dart';

/// Authenticated landing resolver:
/// - 1 active flat -> auto-navigates to `/flats/:flatId/dashboard`
/// - Multiple flats -> resolves saved flat or shows `Select Flat`
/// - 0 flats -> shows Create Flat / Join Flat onboarding
class FlatEntryScreen extends ConsumerStatefulWidget {
  const FlatEntryScreen({super.key});

  @override
  ConsumerState<FlatEntryScreen> createState() => _FlatEntryScreenState();
}

class _FlatEntryScreenState extends ConsumerState<FlatEntryScreen> {
  String? _navigatedFlatId;
  bool _checkingLastSelected = false;

  Future<void> _resolveMultipleFlats(List<Flat> activeFlats) async {
    if (_checkingLastSelected) return;
    _checkingLastSelected = true;
    final user = ref.read(authStateStreamProvider).value;
    if (user == null) {
      _checkingLastSelected = false;
      return;
    }
    final lastId =
        await ref.read(lastSelectedFlatStorageProvider).read(user.id);
    if (!mounted) return;
    if (lastId != null && activeFlats.any((f) => f.id == lastId)) {
      _navigateToDashboard(lastId);
    }
    _checkingLastSelected = false;
  }

  void _navigateToDashboard(String flatId) {
    if (_navigatedFlatId == flatId) return;
    _navigatedFlatId = flatId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.go('/flats/$flatId/dashboard');
      }
    });
  }

  Future<void> _selectFlat(Flat flat) async {
    final user = ref.read(authStateStreamProvider).value;
    if (user != null) {
      await ref
          .read(lastSelectedFlatStorageProvider)
          .write(user.id, flat.id);
    }
    if (!mounted) return;
    context.go('/flats/${flat.id}/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    final flatsAsync = ref.watch(myFlatsProvider);
    final user = ref.watch(authStateStreamProvider).value;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            FlatMaatesLogo(size: 28),
            SizedBox(width: 10),
            Text('FlatMaates'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notification Detection',
            icon: const Icon(Icons.notifications_active_outlined),
            onPressed: () => context.push('/detection/settings'),
          ),
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout),
            onPressed: () =>
                ref.read(authControllerProvider.notifier).signOut(),
          ),
        ],
      ),
      body: flatsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) {
          final msg = err is AppFailure
              ? err.userMessage
              : 'Unable to load your flats. Please check your connection.';
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const FlatMaatesLogo(size: 64),
                  const SizedBox(height: 16),
                  Text(msg, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => ref.invalidate(myFlatsProvider),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        },
        data: (flats) {
          final activeFlats =
              flats.where((f) => f.status == FlatStatus.active).toList();

          if (activeFlats.length == 1) {
            _navigateToDashboard(activeFlats.first.id);
            return const Center(child: CircularProgressIndicator());
          }

          if (activeFlats.length > 1) {
            _resolveMultipleFlats(activeFlats);
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Select Flat',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Choose a flat to open its dashboard.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                ...activeFlats.map(
                  (flat) => Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: const FlatMaatesLogo(size: 40),
                      title: Text(
                        flat.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text('Status: ${flat.status.name.toUpperCase()}'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _selectFlat(flat),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => context.push(AppRoutes.createFlat),
                      icon: const Icon(Icons.add),
                      label: const Text('Create Flat'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.push(AppRoutes.joinFlat),
                      icon: const Icon(Icons.group_add_outlined),
                      label: const Text('Join Flat'),
                    ),
                  ],
                ),
              ],
            );
          }

          // Case C: 0 active flats -> onboarding empty state
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const FlatMaatesLogo(size: 80),
                    const SizedBox(height: 16),
                    Text(
                      'Welcome${user?.fullName != null && user!.fullName!.isNotEmpty ? ', ${user.fullName}' : ''}',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Create a new flat or join an existing one with an invite code to open your Flat Dashboard.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () => context.push(AppRoutes.createFlat),
                      icon: const Icon(Icons.add),
                      label: const Text('Create Flat'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => context.push(AppRoutes.joinFlat),
                      icon: const Icon(Icons.group_add_outlined),
                      label: const Text('Join Flat'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
