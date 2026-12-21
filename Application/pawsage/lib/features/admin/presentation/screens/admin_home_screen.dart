import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/supabse_clint.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

class AdminHomeScreen extends ConsumerStatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  ConsumerState<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends ConsumerState<AdminHomeScreen> {
  int tab = 0;
  bool loading = true;
  bool busy = false;
  String? error;
  List<Map<String, dynamic>> profiles = [];
  List<Map<String, dynamic>> vets = [];
  int pets = 0;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    if (mounted) setState(() { loading = true; error = null; });
    try {
      final db = ref.read(supabaseProvider);
      final p = await db.from('profiles').select().order('created_at', ascending: false);
      final v = await db.from('vet_profiles').select().order('created_at', ascending: false);
      final petRows = await db.from('pets').select('id');
      if (!mounted) return;
      setState(() {
        profiles = List<Map<String, dynamic>>.from(p);
        vets = List<Map<String, dynamic>>.from(v);
        pets = petRows.length;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { error = e.toString(); loading = false; });
    }
  }

  int countRole(String role) => profiles.where((p) => p['role'] == role).length;
  int countVet(String status) => vets.where((v) => v['verification_status'] == status).length;

  void message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> review(Map<String, dynamic> vet, bool approve) async {
    final admin = ref.read(currentUserProvider).value;
    if (admin == null) return;
    String? reason;
    if (!approve) {
      final controller = TextEditingController();
      reason = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Reject vet application'),
          content: TextField(controller: controller, maxLines: 3, decoration: const InputDecoration(hintText: 'Reason for rejection', border: OutlineInputBorder())),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('Reject')),
          ],
        ),
      );
      if (reason == null) return;
      if (reason!.isEmpty) { message('Please enter a rejection reason.'); return; }
    }
    setState(() => busy = true);
    try {
      await ref.read(supabaseProvider).from('vet_profiles').update({
        'verification_status': approve ? 'approved' : 'rejected',
        'rejection_reason': approve ? null : reason,
        'reviewed_by': admin.id,
        'reviewed_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('user_id', vet['user_id']);
      await loadData();
      if (mounted) message(approve ? 'Vet approved successfully.' : 'Application rejected.');
    } catch (e) {
      if (mounted) message('Could not update application: ' + e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).value;
    final pages = [dashboard(), vetApplications(), userList(), profile(user?.fullName ?? 'Administrator', user?.email ?? '')];
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        title: Row(children: [
          Container(width: 38, height: 38, decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.pets_rounded, color: Colors.white)),
          const SizedBox(width: 10),
          const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Pawsage', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            Text('ADMIN CONSOLE', style: TextStyle(fontSize: 9, letterSpacing: 1.4, color: AppColors.textSecondary, fontWeight: FontWeight.w700)),
          ]),
        ]),
        actions: [IconButton(onPressed: loadData, tooltip: 'Refresh', icon: const Icon(Icons.refresh)), const SizedBox(width: 6)],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : error != null
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.cloud_off_outlined, size: 42, color: AppColors.error),
                  const SizedBox(height: 12),
                  const Text('Unable to load admin data', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text(error!, textAlign: TextAlign.center, maxLines: 4, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 14),
                  FilledButton.icon(onPressed: loadData, icon: const Icon(Icons.refresh), label: const Text('Try again')),
                ])))
              : IndexedStack(index: tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (value) => setState(() => tab = value),
        backgroundColor: Colors.white,
        indicatorColor: AppColors.primarySoft,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard), label: 'Overview'),
          NavigationDestination(icon: Icon(Icons.verified_user_outlined), selectedIcon: Icon(Icons.verified_user), label: 'Vet review'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Users'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }

  Widget dashboard() => RefreshIndicator(
    onRefresh: loadData,
    child: ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 28), children: [
      Text('Good day, Admin 👋', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 5),
      const Text('Here is what is happening across Pawsage.', style: TextStyle(color: AppColors.textSecondary)),
      const SizedBox(height: 20),
      GridView.count(
        crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.48,
        children: [
          stat('Total users', profiles.length.toString(), Icons.people_alt_outlined, const Color(0xFFEAF1FF), const Color(0xFF4169B1)),
          stat('Pet owners', countRole('owner').toString(), Icons.favorite_border, const Color(0xFFFFEEF0), const Color(0xFFD45B72)),
          stat('Registered pets', pets.toString(), Icons.pets, const Color(0xFFEAF6EF), AppColors.primary),
          stat('Pending vets', countVet('pending').toString(), Icons.pending_actions, const Color(0xFFFFF4E5), const Color(0xFFB7791F)),
        ],
      ),
      const SizedBox(height: 22),
      section('Platform snapshot', 'Live counts'),
      const SizedBox(height: 10),
      panel(Column(children: [
        metric(Icons.verified_rounded, 'Approved veterinarians', countVet('approved').toString(), AppColors.success),
        const Divider(height: 22),
        metric(Icons.admin_panel_settings_outlined, 'Administrators', countRole('admin').toString(), AppColors.primary),
        const Divider(height: 22),
        metric(Icons.person_outline, 'Pet owners', countRole('owner').toString(), const Color(0xFF4169B1)),
      ])),
      const SizedBox(height: 22),
      section('Needs your attention', 'Review queue'),
      const SizedBox(height: 10),
      panel(ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const CircleAvatar(backgroundColor: Color(0xFFFFF4E5), child: Icon(Icons.fact_check_outlined, color: Color(0xFFB7791F))),
        title: const Text('Vet applications', style: TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(countVet('pending').toString() + ' application(s) waiting for review'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => setState(() => tab = 1),
      )),
    ]),
  );

  Widget vetApplications() {
    final pending = vets.where((v) => v['verification_status'] == 'pending').toList();
    final reviewed = vets.where((v) => v['verification_status'] != 'pending').toList();
    return ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 24), children: [
      Text('Vet applications', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 5),
      const Text('Verify professional details before granting access.', style: TextStyle(color: AppColors.textSecondary)),
      const SizedBox(height: 18),
      section('Pending review', pending.length.toString()),
      const SizedBox(height: 10),
      if (pending.isEmpty) empty('No pending applications', 'New vet applications will appear here.'),
      ...pending.map((v) => vetCard(v, true)),
      const SizedBox(height: 20),
      section('Reviewed applications', reviewed.length.toString()),
      const SizedBox(height: 10),
      if (reviewed.isEmpty) empty('Nothing reviewed yet', 'Approved and rejected applications will appear here.'),
      ...reviewed.map((v) => vetCard(v, false)),
    ]);
  }

  Widget vetCard(Map<String, dynamic> vet, bool pending) {
    final status = (vet['verification_status'] ?? 'pending').toString();
    return Container(
      margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFECECF0))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const CircleAvatar(backgroundColor: AppColors.primarySoft, child: Icon(Icons.medical_services_outlined, color: AppColors.primary)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text((vet['clinic_name'] ?? 'Veterinary clinic').toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
            Text('License: ' + (vet['license_number'] ?? 'Not provided').toString(), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ])),
          statusChip(status),
        ]),
        const SizedBox(height: 12),
        detail('Degree', vet['degree_name']),
        detail('University', vet['university']),
        detail('License authority', vet['license_authority']),
        detail('City', vet['clinic_city']),
        if (status == 'rejected') detail('Reason', vet['rejection_reason']),
        if (pending) ...[
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: busy ? null : () => review(vet, false), style: OutlinedButton.styleFrom(foregroundColor: AppColors.error), child: const Text('Reject'))),
            const SizedBox(width: 10),
            Expanded(child: FilledButton.icon(onPressed: busy ? null : () => review(vet, true), icon: const Icon(Icons.check, size: 18), label: const Text('Approve'), style: FilledButton.styleFrom(backgroundColor: AppColors.primary))),
          ]),
        ],
      ]),
    );
  }

  Widget userList() => ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 24), children: [
    Text('Platform users', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
    const SizedBox(height: 5),
    Text(profiles.length.toString() + ' registered account(s)', style: const TextStyle(color: AppColors.textSecondary)),
    const SizedBox(height: 16),
    ...profiles.map((p) {
      final name = (p['full_name'] ?? 'Unnamed user').toString();
      final role = (p['role'] ?? 'owner').toString();
      return Container(
        margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFECECF0))),
        child: Row(children: [
          CircleAvatar(backgroundColor: AppColors.primarySoft, child: Text(name.isEmpty ? '?' : name[0].toUpperCase(), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
            Text((p['email'] ?? '').toString(), style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ])),
          statusChip(role),
        ]),
      );
    }),
  ]);

  Widget profile(String name, String email) => ListView(padding: const EdgeInsets.all(22), children: [
    const SizedBox(height: 20),
    const CircleAvatar(radius: 42, backgroundColor: AppColors.primarySoft, child: Icon(Icons.admin_panel_settings_rounded, color: AppColors.primary, size: 42)),
    const SizedBox(height: 14),
    Text(name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
    const SizedBox(height: 4),
    Text(email, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
    const SizedBox(height: 10),
    const Center(child: Chip(label: Text('Administrator'), avatar: Icon(Icons.verified_user_outlined, size: 16))),
    const SizedBox(height: 24),
    panel(ListTile(
      leading: const Icon(Icons.logout, color: AppColors.error),
      title: const Text('Sign out', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700)),
      onTap: () async {
        final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
          title: const Text('Sign out?'),
          content: const Text('You will need to sign in again.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sign out')),
          ],
        ));
        if (ok == true) await ref.read(authRepositoryProvider).signOut();
      },
    )),
  ]);

  Widget stat(String label, String value, IconData icon, Color bg, Color fg) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFECECF0))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Container(width: 35, height: 35, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(11)), child: Icon(icon, color: fg, size: 19)),
      Text(value, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
      Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
    ]),
  );

  Widget section(String title, String trailing) => Row(children: [
    Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
    Text(trailing, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
  ]);

  Widget panel(Widget child) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFECECF0))),
    child: child,
  );

  Widget metric(IconData icon, String label, String value, Color color) => Row(children: [
    Icon(icon, color: color), const SizedBox(width: 12),
    Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
    Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
  ]);

  Widget detail(String label, dynamic value) {
    final shown = (value ?? '').toString();
    if (shown.isEmpty) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.only(bottom: 5), child: Text(label + ': ' + shown, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)));
  }

  Widget statusChip(String value) {
    final approved = value == 'approved' || value == 'admin';
    final rejected = value == 'rejected';
    final color = approved ? AppColors.success : rejected ? AppColors.error : const Color(0xFFB7791F);
    final bg = approved ? const Color(0xFFEAF6EF) : rejected ? AppColors.errorFill : const Color(0xFFFFF4E5);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(value.toUpperCase(), style: TextStyle(fontSize: 9.5, letterSpacing: .4, fontWeight: FontWeight.w800, color: color)),
    );
  }

  Widget empty(String title, String subtitle) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFECECF0))),
    child: Column(children: [
      const Icon(Icons.inbox_outlined, size: 30, color: AppColors.textHint),
      const SizedBox(height: 8),
      Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 3),
      Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
    ]),
  );
}
