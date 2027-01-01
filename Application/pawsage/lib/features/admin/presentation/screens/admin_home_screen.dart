import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  List<Map<String, dynamic>> vetDocuments = [];
  int pets = 0;
  String userSearchQuery = '';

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
      // Sprint 2 TID20: review the oldest pending applications first.
      final v = await db.from('vet_profiles').select().order('created_at', ascending: true);
      final docs = await db.from('vet_documents').select().order('created_at', ascending: true);
      final petRows = await db.from('pets').select('id');
      if (!mounted) return;
      setState(() {
        profiles = List<Map<String, dynamic>>.from(p);
        vets = List<Map<String, dynamic>>.from(v);
        vetDocuments = List<Map<String, dynamic>>.from(docs);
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

  Future<void> review(Map<String, dynamic> vet, bool approve, {bool requestChanges = false}) async {
    final admin = ref.read(currentUserProvider).value;
    if (admin == null) return;
    String? reason;
    if (!approve) {
      final controller = TextEditingController();
      reason = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(requestChanges ? 'Request new documents' : 'Reject vet application'),
          content: TextField(controller: controller, maxLines: 3, decoration: InputDecoration(hintText: requestChanges ? 'Tell the vet which documents need updating' : 'Reason for rejection', border: const OutlineInputBorder())),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: Text(requestChanges ? 'Request changes' : 'Reject')),
          ],
        ),
      );
      if (!mounted || reason == null) return;
      if (reason.isEmpty) { message('Please enter a rejection reason.'); return; }
    }
    setState(() => busy = true);
    try {
      await ref.read(supabaseProvider).from('vet_profiles').update({
        'verification_status': requestChanges ? 'pending' : approve ? 'approved' : 'rejected',
        'rejection_reason': approve ? null : reason,
        'reviewed_by': admin.id,
        'reviewed_at': DateTime.now().toUtc().toIso8601String(),
      })
          .eq('user_id', vet['user_id'])
          .select('user_id')
          .single();
      await loadData();
      if (mounted) message(requestChanges ? 'Changes requested.' : approve ? 'Vet approved successfully.' : 'Application rejected.');
    } catch (e) {
      if (mounted) message('Could not update application: $e');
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
        crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.22,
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
        subtitle: Text('${countVet('pending')} application(s) waiting for review'),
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
            Text("License: ${vet['license_number'] ?? 'Not provided'}", style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ])),
          statusChip(status),
        ]),
        const SizedBox(height: 12),
        detail('Degree', vet['degree_name']),
        detail('University', vet['university']),
        detail('License authority', vet['license_authority']),
        detail('City', vet['clinic_city']),
        detail('Experience', vet['experience_years'] == null ? null : '${vet['experience_years']} years'),
        if (status == 'rejected') detail('Reason', vet['rejection_reason']),
        if (status == 'pending' && vet['rejection_reason'] != null)
          detail('Reviewer note', vet['rejection_reason']),
        const SizedBox(height: 10),
        Align(alignment: Alignment.centerLeft, child: OutlinedButton.icon(
          onPressed: () => showVetDetails(vet),
          icon: const Icon(Icons.folder_open_outlined, size: 18),
          label: const Text('View full application & documents'),
        )),
        if (pending) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: busy ? null : () => review(vet, false, requestChanges: true),
            icon: const Icon(Icons.edit_document),
            label: const Text('Request changes'),
          ),
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: busy ? null : () => review(vet, false), style: OutlinedButton.styleFrom(foregroundColor: AppColors.error), child: const Text('Reject'))),
            const SizedBox(width: 10),
            Expanded(child: FilledButton.icon(onPressed: busy ? null : () => review(vet, true), icon: const Icon(Icons.check, size: 18), label: const Text('Approve'), style: FilledButton.styleFrom(backgroundColor: AppColors.primary))),
          ]),
        ],
      ]),
    );
  }

  Future<void> showVetDetails(Map<String, dynamic> vet) async {
    final userId = vet['user_id'].toString();
    final profile = profiles.cast<Map<String, dynamic>?>().firstWhere(
      (p) => p?['id']?.toString() == userId,
      orElse: () => null,
    );
    final documents = vetDocuments.where((d) => d['vet_id']?.toString() == userId).toList();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Vet verification details'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Personal information', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                detail('Full name', profile?['full_name']),
                detail('Email', profile?['email']),
                detail('Phone', profile?['phone']),
                detail('Account created', profile?['created_at']),
                const Divider(height: 24),
                const Text('Professional information', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                detail('Clinic', vet['clinic_name']),
                detail('Degree', vet['degree_name']),
                detail('University', vet['university']),
                detail('Graduation year', vet['graduation_year']),
                detail('License number', vet['license_number']),
                detail('License authority', vet['license_authority']),
                detail('License expiry', vet['license_expiry']),
                detail('Experience', vet['experience_years'] == null ? null : '${vet['experience_years']} years'),
                detail('Clinic city', vet['clinic_city']),
                detail('Clinic address', vet['clinic_address']),
                detail('Application submitted', vet['created_at']),
                detail('Verification status', vet['verification_status']),
                if (vet['rejection_reason'] != null) detail('Rejection reason', vet['rejection_reason']),
                const Divider(height: 24),
                const Text('Verification documents', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                if (documents.isEmpty)
                  const Text('No documents uploaded for this application.', style: TextStyle(color: AppColors.textSecondary))
                else
                  ...documents.map((doc) => _documentTile(doc)),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _documentTile(Map<String, dynamic> doc) {
    return FutureBuilder<String>(
      future: ref.read(supabaseProvider).storage
          .from('vet-documents')
          .createSignedUrl(doc['file_path'].toString(), 900),
      builder: (context, snapshot) {
        final url = snapshot.data;
        final type = (doc['doc_type'] ?? 'Document').toString().replaceAll('_', ' ');
        final path = (doc['file_path'] ?? '').toString();
        final isImage = path.toLowerCase().endsWith('.png') ||
            path.toLowerCase().endsWith('.jpg') ||
            path.toLowerCase().endsWith('.jpeg');
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFECECF0)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(type.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
              const SizedBox(height: 6),
              if (snapshot.connectionState == ConnectionState.waiting)
                const LinearProgressIndicator()
              else if (snapshot.hasError)
                Text('Could not load document: ${snapshot.error}', style: const TextStyle(color: AppColors.error, fontSize: 12))
              else if (url != null && isImage)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(url, height: 190, width: double.infinity, fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Text('Image preview unavailable')),
                )
              else if (url != null)
                const Text('PDF/document is ready. Copy its secure link and open it in your browser.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              if (url != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: url));
                      if (mounted) message('Secure document link copied. It expires in 15 minutes.');
                    },
                    icon: const Icon(Icons.copy, size: 16),
                    label: const Text('Copy secure link'),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget userList() {
    final query = userSearchQuery.trim().toLowerCase();
    final filteredProfiles = profiles.where((p) {
      if (query.isEmpty) return true;
      final searchable = [
        p['full_name'],
        p['email'],
        p['id'],
        p['role'],
        p['account_status'],
      ].where((value) => value != null).join(' ').toLowerCase();
      return searchable.contains(query);
    }).toList();

    return ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 24), children: [
      Text('Platform users', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 5),
      Text('${profiles.length} registered account(s)', style: const TextStyle(color: AppColors.textSecondary)),
      const SizedBox(height: 16),
      TextField(
        onChanged: (value) => setState(() => userSearchQuery = value),
        decoration: InputDecoration(
          hintText: 'Search by name, email, ID or role...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: userSearchQuery.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  onPressed: () => setState(() => userSearchQuery = ''),
                  icon: const Icon(Icons.close),
                ),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFECECF0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFECECF0)),
          ),
        ),
      ),
      const SizedBox(height: 14),
      if (filteredProfiles.isEmpty)
        empty(
          'No users found',
          query.isEmpty ? 'Registered users will appear here.' : 'Try another name, email, ID or role.',
        ),
      ...filteredProfiles.map((p) {
      final name = (p['full_name'] ?? 'Unnamed user').toString();
      final role = (p['role'] ?? 'owner').toString();
      final restricted = p['account_status'] == 'restricted';
      final userId = (p['id'] ?? '').toString();
      return Container(
        margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFECECF0))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(backgroundColor: AppColors.primarySoft, child: Text(name.isEmpty ? '?' : name[0].toUpperCase(), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text((p['email'] ?? '').toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ])),
            const SizedBox(width: 8),
            statusChip(role),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            statusChip(restricted ? 'restricted' : 'active'),
            const Spacer(),
            if (role != 'admin')
              TextButton.icon(
                onPressed: busy || userId.isEmpty ? null : () => changeAccountAccess(userId, restricted),
                icon: Icon(restricted ? Icons.lock_open_outlined : Icons.block_outlined, size: 17),
                label: Text(restricted ? 'Restore account' : 'Restrict account'),
                style: TextButton.styleFrom(foregroundColor: restricted ? AppColors.primary : AppColors.error),
              ),
          ]),
        ]),
      );
      }),
    ]);
  }

  Future<void> changeAccountAccess(String userId, bool currentlyRestricted) async {
    final restrict = !currentlyRestricted;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(restrict ? 'Restrict this account?' : 'Restore this account?'),
        content: Text(restrict
            ? 'This user will be blocked from signing in until an administrator restores access.'
            : 'This user will be able to sign in again.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(restrict ? 'Restrict' : 'Restore')),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => busy = true);
    try {
      final response = await ref.read(supabaseProvider).functions.invoke(
        'admin-account-access',
        body: {'user_id': userId, 'action': restrict ? 'restrict' : 'restore'},
      );
      if (response.status < 200 || response.status >= 300) {
        throw Exception('Request failed (${response.status}).');
      }
      await loadData();
      if (mounted) message(restrict ? 'Account restricted.' : 'Account restored.');
    } catch (e) {
      if (mounted) message('Could not change account access: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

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
    panel(Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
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
      ),
    )),
  ]);

  Widget stat(String label, String value, IconData icon, Color bg, Color fg) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFECECF0))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Container(width: 35, height: 35, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(11)), child: Icon(icon, color: fg, size: 19)),
      Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
      Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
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
    return Padding(padding: const EdgeInsets.only(bottom: 5), child: Text('$label: $shown', style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)));
  }

  Widget statusChip(String value) {
    final approved = value == 'approved' || value == 'admin';
    final rejected = value == 'rejected';
    final color = approved ? AppColors.success : rejected ? AppColors.error : const Color(0xFFB7791F);
    final bg = approved ? const Color(0xFFEAF6EF) : rejected ? AppColors.errorFill : const Color(0xFFFFF4E5);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(value.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9.5, letterSpacing: .4, fontWeight: FontWeight.w800, color: color)),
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
