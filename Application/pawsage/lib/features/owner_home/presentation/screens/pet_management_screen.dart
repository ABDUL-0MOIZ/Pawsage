import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/pet_store.dart';
import 'owner_home_screen.dart';

export 'owner_home_screen.dart' show OwnerWorkspace, PetAction;

/// Compatibility entry point for the pet preview and existing dashboard links.
/// Share one workspace and one set of Dart part files with OwnerHomeScreen.
class PetManagementScreen extends ConsumerWidget {
  const PetManagementScreen({super.key, this.openAddOnStart = false});

  final bool openAddOnStart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(currentUserProvider);
    if (currentUser.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (currentUser.hasError) {
      return const Scaffold(
        body: Center(child: Text('Unable to load user information.')),
      );
    }

    final id = currentUser.value?.id;
    if (id == null) {
      return const Scaffold(
        body: Center(child: Text('Please login to continue.')),
      );
    }

    return OwnerWorkspace(
      key: ValueKey(id),
      store: ref.watch(petStoreProvider(id)),
      signOut: () => ref.read(authRepositoryProvider).signOut(),
      openAddOnStart: openAddOnStart,
    );
  }
}
