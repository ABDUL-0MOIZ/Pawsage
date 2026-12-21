import 'package:flutter/material.dart';

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_botton.dart';
import 'package:pawsage/core/config/supabse_clint.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/pet_store.dart';
part 'pet_form.dart';
part 'pet_views.dart';

enum _Page { home, switchPet, add, edit, guide }

typedef PetAction = void Function(BuildContext context, String petId);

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

class OwnerWorkspace extends StatefulWidget {
  const OwnerWorkspace({
    super.key,
    required this.store,
    required this.signOut,
    this.onSchedule,
    this.onHistory,
    this.choosePhoto,
    this.openAddOnStart = false,
  });
  final PetStore store;
  final PetAction? onSchedule, onHistory;
  final Future<XFile?> Function()? choosePhoto;
  final Future<void> Function() signOut;
  final bool openAddOnStart;
  @override
  State<OwnerWorkspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<OwnerWorkspace> {
  late final List<_Page> stack = widget.openAddOnStart
      ? [_Page.home, _Page.add]
      : [_Page.home];
  _Page get page => stack.last;
  List<Pet> pets = [];
  String? selected, error;
  Pet get pet => pets.firstWhere((p) => p.id == selected);
  bool loading = true;
  final photos = <String, Future<Uint8List>>{};
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await widget.store.load();
      if (!mounted) return;
      setState(() {
        pets = result;
        if (selected != null && !pets.any((p) => p.id == selected)) {
          selected = pets.firstOrNull?.id;
          stack.removeRange(1, stack.length);
        } else if (selected == null) {
          selected = pets.firstOrNull?.id;
        }
        loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          error =
              'Could not load your pets. Check your connection and try again.';
        });
      }
    }
  }

  void go(_Page target) => setState(() => stack.add(target));
  void back() => setState(() {
    if (stack.length > 1) stack.removeLast();
  });
  void selectPet(String id) => setState(() {
    selected = id;
    stack.removeRange(1, stack.length);
  });
  void message(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> saved(String id) async {
    if (!mounted) return;
    selectPet(id);
    await load();
    if (mounted && error == null) message('Pet saved');
  }

  Future<void> signOut() async {
    try {
      await widget.signOut();
    } catch (_) {
      if (mounted) message('Could not sign out. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final root = page == _Page.home;
    return PopScope(
      canPop: root,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !root) back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 510),
              child: RefreshIndicator(
                onRefresh: load,
                color: AppColors.primary,
                backgroundColor: Colors.white,
                notificationPredicate: (notification) =>
                    root && !loading && notification.depth == 0,
                child: SingleChildScrollView(
                  key: ValueKey(page),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      Row(
                        children: [
                          if (!root) BackButton(onPressed: back),
                          const Icon(Icons.pets, color: AppColors.primary),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Pawsage',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (root)
                            TextButton(
                              onPressed: signOut,
                              child: const Text('Sign Out'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (loading)
                        const Center(
                          child: CircularProgressIndicator(
                            semanticsLabel: 'Loading pets',
                          ),
                        )
                      else if (error != null) ...[
                        Semantics(liveRegion: true, child: Text(error!)),
                        AppButton(label: 'Retry', onPressed: load),
                      ] else
                        ...content(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
