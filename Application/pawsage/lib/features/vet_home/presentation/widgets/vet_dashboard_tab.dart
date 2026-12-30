import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/accents.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../../../core/widgets/coming_soon.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/pet_avatar.dart';
import '../../../../core/widgets/quick_action_grid.dart';
import '../../../../core/widgets/round_icon_button.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../vaccination/presentation/screens/vet_patient_vaccinations_screen.dart';
import '../../domain/entities/appointment.dart';
import '../../domain/entities/vet_dashboard.dart';
import '../providers/vet_home_providers.dart';

class VetDashboardTab extends ConsumerStatefulWidget {
  const VetDashboardTab({super.key});

  @override
  ConsumerState<VetDashboardTab> createState() => _VetDashboardTabState();
}

class _VetDashboardTabState extends ConsumerState<VetDashboardTab> {
  // Jis request par kaam chal raha ho uske buttons band rehte hain
  final Set<String> _busy = {};

  Future<void> _respond(Appointment a, {required bool accept}) async {
    if (!accept) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Reject this request?'),
          content: Text(
            "${a.ownerName} will be told that ${a.petName}'s appointment was declined.",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text('Reject'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() => _busy.add(a.id));
    try {
      await ref.read(vetDashboardProvider.notifier).respond(a, accept: accept);
      if (mounted) {
        showAppSnackBar(
          context,
          accept ? "${a.petName} added to today's schedule." : 'Request rejected.',
        );
      }
    } catch (e) {
      if (mounted) showAppSnackBar(context, AppException.from(e).message);
    } finally {
      if (mounted) setState(() => _busy.remove(a.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(vetDashboardProvider);
    final user = ref.watch(currentUserProvider).value;
    final name = vetDisplayName(user?.fullName ?? 'Doctor');

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () => ref.read(vetDashboardProvider.notifier).reload(),
        child: state.when(
          skipLoadingOnReload: true,
          loading: () => AppSkeleton(
            isLoading: true,
            child: _content(name, VetDashboard.placeholder()),
          ),
          error: (e, _) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              const SizedBox(height: 120),
              ErrorView(
                message: AppException.from(e).message,
                onRetry: () => ref.invalidate(vetDashboardProvider),
              ),
            ],
          ),
          data: (d) => _content(name, d),
        ),
      ),
    );
  }

  Widget _content(String name, VetDashboard d) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        _Header(
          name: name,
          notifications: d.pending,
          onBell: () => showComingSoon(context, 'Notifications'),
          onChat: () => showComingSoon(context, 'Messages'),
        ),
        const SizedBox(height: 22),
        SectionHeader(
          title: "Today's Overview",
          actionLabel: 'View All',
          onAction: () => showComingSoon(context, 'Overview'),
        ),
        const SizedBox(height: 12),
        _StatGrid(dashboard: d),
        const SizedBox(height: 22),
        SectionHeader(
          title: 'Appointment Requests',
          badge: d.pending,
          actionLabel: 'View All',
          onAction: () => showComingSoon(context, 'Appointment requests'),
        ),
        const SizedBox(height: 12),
        if (d.requests.isEmpty)
          const _EmptyCard(
            icon: Icons.inbox_outlined,
            text: 'No pending requests. New appointment requests will appear here.',
          )
        else
          for (final request in d.requests) ...[
            _RequestCard(
              appointment: request,
              busy: _busy.contains(request.id),
              onAccept: () => _respond(request, accept: true),
              onReject: () => _respond(request, accept: false),
            ),
            const SizedBox(height: 12),
          ],
        const SizedBox(height: 10),
        SectionHeader(
          title: "Today's Schedule",
          actionLabel: 'View Calendar',
          onAction: () => showComingSoon(context, 'Calendar'),
        ),
        const SizedBox(height: 12),
        if (d.schedule.isEmpty)
          const _EmptyCard(
            icon: Icons.event_busy_outlined,
            text: 'Nothing scheduled for today.',
          )
        else
          _ScheduleList(
            items: d.schedule,
            onTap: () => showComingSoon(context, 'Appointment details'),
          ),
        const SizedBox(height: 22),
        const SectionHeader(title: 'Quick Actions'),
        const SizedBox(height: 12),
        SurfaceCard(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
          child: QuickActionGrid(
            actions: [
              QuickAction(
                label: 'My Patients',
                icon: Icons.groups_rounded,
                accent: Accent.green,
                onTap: () => showComingSoon(context, 'My patients'),
              ),
              QuickAction(
                label: 'Appointments',
                icon: Icons.calendar_month_rounded,
                accent: Accent.blue,
                onTap: () => showComingSoon(context, 'Appointments'),
              ),
              QuickAction(
                label: 'Medical Records',
                icon: Icons.folder_open_rounded,
                accent: Accent.green,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const VetPatientVaccinationsScreen(),
                  ),
                ),
              ),
              QuickAction(
                label: 'Prescriptions',
                icon: Icons.receipt_long_rounded,
                accent: Accent.violet,
                onTap: () => showComingSoon(context, 'Prescriptions'),
              ),
              QuickAction(
                label: 'Lab Results',
                icon: Icons.science_outlined,
                accent: Accent.rose,
                onTap: () => showComingSoon(context, 'Lab results'),
              ),
              QuickAction(
                label: 'Earnings',
                icon: Icons.account_balance_wallet_outlined,
                accent: Accent.gold,
                onTap: () => showComingSoon(context, 'Earnings'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.name,
    required this.notifications,
    required this.onBell,
    required this.onChat,
  });

  final String name;
  final int notifications;
  final VoidCallback onBell;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: AppColors.primarySoft,
          child: Text(
            initialsOf(withoutDrTitle(name)),
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${greetingFor(DateTime.now())} 👋',
                  style: theme.textTheme.bodyMedium),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Accent.green.background,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.verified_user_rounded,
                        size: 14, color: Accent.green.foreground),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Verified Veterinary Professional',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Accent.green.foreground,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        RoundIconButton(
          icon: Icons.notifications_none_rounded,
          tooltip: 'Notifications',
          count: notifications,
          onTap: onBell,
        ),
        const SizedBox(width: 8),
        RoundIconButton(
          icon: Icons.chat_bubble_outline_rounded,
          tooltip: 'Messages',
          onTap: onChat,
        ),
      ],
    );
  }
}

class _StatGrid extends StatelessWidget {
  const _StatGrid({required this.dashboard});

  final VetDashboard dashboard;

  String _two(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: 142,
      ),
      children: [
        _StatCard(
          icon: Icons.event_available_outlined,
          accent: Accent.green,
          value: _two(dashboard.appointmentsToday),
          label: 'Appointments Today',
        ),
        _StatCard(
          icon: Icons.schedule_outlined,
          accent: Accent.amber,
          value: _two(dashboard.pending),
          label: 'Pending Requests',
        ),
        _StatCard(
          icon: Icons.medical_services_outlined,
          accent: Accent.blue,
          value: _two(dashboard.completed),
          label: 'Completed Consultations',
        ),
        _StatCard(
          icon: Icons.description_outlined,
          accent: Accent.violet,
          value: _two(dashboard.prescriptions),
          label: 'Prescriptions Issued',
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.accent,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Accent accent;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent.foreground, size: 22),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.appointment,
    required this.busy,
    required this.onAccept,
    required this.onReject,
  });

  final Appointment appointment;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    final theme = Theme.of(context);
    final dayLabel =
        isSameDay(a.time, DateTime.now()) ? 'Today' : formatDate(a.time);

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PetAvatar(name: a.petName, photoUrl: a.photoUrl, size: 56),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.petName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text('${a.breed} • ${a.ageText}',
                        style: theme.textTheme.bodyMedium),
                    Text('Owner: ${a.ownerName}',
                        style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Accent.green.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Icon(Icons.event_outlined,
                        size: 16, color: Accent.green.foreground),
                    const SizedBox(height: 2),
                    Text(dayLabel,
                        style: const TextStyle(
                            fontSize: 11.5, color: AppColors.textSecondary)),
                    Text(
                      formatTime(a.time),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: busy ? null : onReject,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    minimumSize: const Size.fromHeight(44),
                    side: const BorderSide(color: Color(0x66C62828)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Reject'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: busy ? null : onAccept,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                    disabledBackgroundColor: AppColors.primary,
                    disabledForegroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                            semanticsLabel: 'Loading',
                          ),
                        )
                      : const Text('Accept'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScheduleList extends StatelessWidget {
  const _ScheduleList({required this.items, required this.onTap});

  final List<Appointment> items;
  final VoidCallback onTap;

  static const _accents = [
    Accent.green,
    Accent.amber,
    Accent.violet,
    Accent.blue,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 72),
            InkWell(
              onTap: onTap,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _accents[i % _accents.length].background,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.pets,
                        size: 22,
                        color: _accents[i % _accents.length].foreground,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            items[i].petName,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            '${items[i].breed} • ${items[i].ageText}',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      formatTime(items[i].time),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.textHint),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      child: Row(
        children: [
          Icon(icon, color: AppColors.textHint, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
