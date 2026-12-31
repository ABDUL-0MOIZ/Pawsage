import '../../../../core/widgets/coming_soon.dart';
import '../../../vaccination/presentation/providers/vaccination_providers.dart';
import '../../../health_records/presentation/screens/pet_timeline_screen.dart';
import '../../../vaccination/domain/entities/vaccination_pet.dart';
import '../../../vaccination/presentation/screens/vaccination_schedule_screen.dart';
import '../../../vaccination/data/services/vaccination_reminder_service.dart';
import 'package:flutter/material.dart';

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_botton.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/pet_store.dart';
import '../../../../core/constants/accents.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_shell.dart';
import 'vet_search_tab.dart';
import '../../../../core/widgets/quick_action_grid.dart';
import '../../../../core/widgets/round_icon_button.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../../shared/widgets/profile_tab.dart';
part 'owner_dashboard_tab.dart';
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
    this.openAddOnStart = false,
  });
  final String? ownerName;
  final bool openAddOnStart;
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
    load().then((_) { if (mounted && dashboardEnabled) initReminders(); });
  }

  void openHistory(String id) {
    if (!mounted || loading || !pets.any((item) => item.id == id)) return;
    final item = pets.firstWhere((item) => item.id == id);
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PetTimelineScreen(petId: item.id, petName: item.name),
    ));
  }

  void openVaccines(String id) {
    if (!mounted || loading || !pets.any((item) => item.id == id)) return;
    final item = pets.firstWhere((item) => item.id == id);
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => VaccinationScheduleScreen(pet: VaccinationPet(
        id: item.id, name: item.name,
        description: '${item.species} · ${item.breed} · ${item.age} yrs',
      )),
    ));
  }

  Future<void> initReminders() async {
    try {
      final startPet = await VaccinationReminderService.instance.initialize(
        onNotificationTap: (id) async {
          if (mounted && ModalRoute.of(context)?.isCurrent == true) openVaccines(id);
        },
      );
      if (mounted && startPet != null) openVaccines(startPet);
    } catch (e) {
      debugPrint('Reminder setup unavailable: $e');
    }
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
      child: root && dashboardEnabled ? _shell() : _petPage(root),
    );
  }

  Widget _shell() {
    return AppShell(
      index: tab,
      onSelect: switchTab,
      tabs: [
        if (loading || error != null)
          _petPage(true)
        else
          SafeArea(bottom: false, child: RefreshIndicator(
            onRefresh: load,
            child: _Content(
              workspace: this,
              firstName: firstNameOf(widget.ownerName ?? ''),
              pets: pets,
              selected: pets.isEmpty ? null : pet,
              onSelect: selectPet,
            ),
          )),
        _petPage(true),
        VetSearchTab(pets: pets, selected: selected),
        const ProfileTab(),
      ],
      items: const [
        ShellNavItem(
          icon: Icons.home_outlined,
          activeIcon: Icons.home_rounded,
          label: 'Home',
        ),
        ShellNavItem(
          icon: Icons.pets_outlined,
          activeIcon: Icons.pets,
          label: 'My Pets',
        ),
        ShellNavItem(
          icon: Icons.local_hospital_outlined,
          activeIcon: Icons.local_hospital,
          label: 'Vets',
        ),
        ShellNavItem(
          icon: Icons.person_outline,
          activeIcon: Icons.person,
          label: 'Profile',
        ),
      ],
      centerLabel: 'Add Pet',
      centerIcon: Icons.add,
      onCenterTap: () {
        if (!loading && error == null) go(_Page.add);
      },
    );
  }

  Widget _petPage(bool root) => Scaffold(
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
                          if (root && !dashboardEnabled)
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
      );
}
