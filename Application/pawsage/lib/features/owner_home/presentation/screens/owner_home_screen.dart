import 'package:flutter/material.dart';

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_botton.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/pet_store.dart';
part 'pet_form.dart';
part 'pet_views.dart';

enum _Page { home, switchPet, add, edit, guide }

typedef PetAction = void Function(BuildContext context, String petId);

class OwnerHomeScreen extends ConsumerWidget {
  const OwnerHomeScreen({super.key});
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
      ownerName: currentUser.value!.fullName,
      store: ref.watch(petStoreProvider(id)),
      signOut: () => ref.read(authRepositoryProvider).signOut(),
    );
  }
}

class OwnerWorkspace extends StatefulWidget {
  const OwnerWorkspace({
    super.key,
    required this.store,
    required this.signOut,
    this.ownerName,
    this.onSchedule,
    this.onHistory,
    this.choosePhoto,
  });
  final String? ownerName;
  final PetStore store;
  final PetAction? onSchedule, onHistory;
  final Future<XFile?> Function()? choosePhoto;
  final Future<void> Function() signOut;
  @override
  State<OwnerWorkspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<OwnerWorkspace> {
  int tab = 0;
  bool get dashboardEnabled => widget.ownerName != null;

  void switchTab(int index) => setState(() => tab = index);

  final stack = [_Page.home];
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
        if (!pets.any((p) => p.id == selected)) {
          selected = pets.firstOrNull?.id;
          stack.removeRange(1, stack.length);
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
    final atHome = root && tab == 0;
    return PopScope(
      canPop: atHome,
      onPopInvokedWithResult: (popped, _) {
        if (popped || atHome) return;
        if (root) {
          switchTab(0);
        } else {
          back();
        }
      },
      child: Scaffold(
        bottomNavigationBar: root && dashboardEnabled
            ? NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: switchTab,
          backgroundColor: Colors.white,
          indicatorColor: AppColors.primarySoft,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.pets), label: 'My Pets'),
            NavigationDestination(icon: Icon(Icons.favorite_border),
                selectedIcon: Icon(Icons.favorite), label: 'Care'),
          ],
        )
            : null,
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
                  key: ValueKey((page, tab)),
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
                      ] else if (root && dashboardEnabled && tab == 0)
                        ...dashboard()
                      else if (root && dashboardEnabled && tab == 2)
                          ...careHub()
                        else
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

extension _OwnerDashboard on _WorkspaceState {
  List<Widget> firstPet() => [
    panel([
      const Icon(Icons.pets, size: 42, color: AppColors.primary),
      heading('Add your first pet', small: true),
      const Text('Create a profile to see feeding guidance for your cat or dog.'),
    ]),
    action('Add Pet', _Page.add),
  ];

  List<Widget> dashboard() {
    final name = widget.ownerName!.trim().split(RegExp(r'\s+')).first;
    return [
      heading(name.isEmpty ? 'Welcome back' : 'Hello, $name'),
      if (pets.isEmpty)
        ...firstPet()
      else ...[
        Text(pets.length == 1 ? '1 pet in your family' : '${pets.length} pets in your family'),
        Material(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                const Text('Selected pet', style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600)),
                summary(pet),
                Row(children: [
                  Expanded(child: Text('${pet.weight} kg',
                      style: const TextStyle(color: Colors.white, fontSize: 16))),
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    onPressed: () => switchTab(1),
                    label: const Text('View profile'),
                    icon: const Icon(Icons.arrow_forward, size: 18),
                  ),
                ]),
              ],
            ),
          ),
        ),
        if (pets.length > 1) ...[
          heading('Family pets', small: true),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final p in pets)
                ChoiceChip(
                  key: ValueKey(p.id),
                  label: Text(p.name, overflow: TextOverflow.ellipsis),
                  selected: p.id == selected,
                  selectedColor: AppColors.primarySoft,
                  onSelected: (_) => selectPet(p.id),
                ),
            ],
          ),
        ],
        heading('Quick actions', small: true),
        _care('Feeding Guide', 'Food tips for ${pet.name}', () => go(_Page.guide)),
        _care('Care overview', 'Vaccinations and health history', () => switchTab(2)),
        Row(children: [
          Expanded(child: OutlinedButton(
              onPressed: () => go(_Page.edit), child: const Text('Edit Pet'))),
          const SizedBox(width: 12),
          Expanded(child: action('Add Pet', _Page.add)),
        ]),
      ],
    ];
  }

  List<Widget> careHub() {
    if (pets.isEmpty) return [heading('Pet care'), ...firstPet()];
    final schedule = widget.onSchedule;
    final history = widget.onHistory;
    return [
      heading('Care for ${pet.name}'),
      summary(pet),
      if (pets.length > 1)
        TextButton(onPressed: () => go(_Page.switchPet), child: const Text('Switch Pet')),
      _care('Feeding Guide', 'Suitable foods and foods to avoid', () => go(_Page.guide)),
      _care('Vaccination Schedule', 'Next dose and reminders',
          schedule == null ? null : () => schedule(context, pet.id)),
      _care('Health History', 'Visits, treatments and vaccinations',
          history == null ? null : () => history(context, pet.id)),
    ];
  }
}