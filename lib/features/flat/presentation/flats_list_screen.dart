import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/widgets/flatmaates_logo.dart';
import '../../notifications/providers/notifications_providers.dart';
import 'flat_providers.dart';

class FlatsListScreen extends ConsumerWidget {
  const FlatsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flatsAsync = ref.watch(myFlatsProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Flats'),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => context.push(AppRoutes.notifications),
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text('$unreadCount'),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          TextButton.icon(
            onPressed: () => context.push(AppRoutes.joinFlat),
            icon: const Icon(Icons.group_add_outlined),
            label: const Text('Join'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.createFlat),
        icon: const Icon(Icons.add),
        label: const Text('Create Flat'),
      ),
      body: flatsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) {
          final msg = err is AppFailure
              ? err.userMessage
              : 'Unable to load your flats.';
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(msg, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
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
          if (flats.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const FlatMaatesLogo(size: 72),
                    const SizedBox(height: 16),
                    Text(
                      'No flats yet',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Create a new flat or join an existing one with an invite code.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 12,
                      children: [
                        FilledButton(
                          onPressed: () => context.push(AppRoutes.createFlat),
                          child: const Text('Create Flat'),
                        ),
                        OutlinedButton(
                          onPressed: () => context.push(AppRoutes.joinFlat),
                          child: const Text('Join with Code'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(myFlatsProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: flats.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final flat = flats[index];
                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.apartment),
                    ),
                    title: Text(flat.name),
                    subtitle: flat.description == null
                        ? Text('Status: ${flat.status.dbValue}')
                        : Text(flat.description!),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/flats/${flat.id}/dashboard'),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
