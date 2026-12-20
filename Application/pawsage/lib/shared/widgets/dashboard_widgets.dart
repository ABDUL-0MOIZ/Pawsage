import 'package:flutter/material.dart';

class DashboardCard extends StatelessWidget {
  const DashboardCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE9EFED)),
          boxShadow: const [
            BoxShadow(color: Color(0x08000000), blurRadius: 12, offset: Offset(0, 4)),
          ],
        ),
        child: child,
      );
}

class DashboardSectionTitle extends StatelessWidget {
  const DashboardSectionTitle(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF172B3A)))),
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(40, 32)),
              child: Text(action!, style: const TextStyle(fontSize: 12, color: Color(0xFF087F73))),
            ),
          if (action != null) const Icon(Icons.chevron_right, size: 18, color: Color(0xFF087F73)),
        ],
      );
}

class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    super.key,
    required this.name,
    required this.subtitle,
    required this.initials,
    this.verified = false,
    this.notificationCount = 2,
    this.onNotifications,
    this.onMessages,
  });

  final String name;
  final String subtitle;
  final String initials;
  final bool verified;
  final int notificationCount;
  final VoidCallback? onNotifications;
  final VoidCallback? onMessages;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 31,
            backgroundColor: const Color(0xFFE3F4EF),
            child: Text(initials, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF087F73))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Good morning,', style: TextStyle(color: Color(0xFF687780), fontSize: 13)),
              Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF172B3A))),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF687780))),
              if (verified) ...[
                const SizedBox(height: 5),
                const Row(children: [
                  Icon(Icons.verified, size: 15, color: Color(0xFF078875)),
                  SizedBox(width: 4),
                  Text('Verified Veterinary Professional', style: TextStyle(fontSize: 10, color: Color(0xFF078875), fontWeight: FontWeight.w600)),
                ]),
              ],
            ]),
          ),
          _HeaderIcon(icon: Icons.notifications_none_rounded, count: notificationCount, onTap: onNotifications),
          const SizedBox(width: 5),
          _HeaderIcon(icon: Icons.chat_bubble_outline_rounded, onTap: onMessages),
        ],
      );
}

class _HeaderIcon extends StatelessWidget {
  const _HeaderIcon({required this.icon, this.count = 0, this.onTap});
  final IconData icon;
  final int count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Stack(children: [
        IconButton(
          onPressed: onTap,
          icon: Icon(icon, color: const Color(0xFF24343C)),
          style: IconButton.styleFrom(backgroundColor: Colors.white, side: const BorderSide(color: Color(0xFFE8EEEC))),
        ),
        if (count > 0)
          Positioned(right: 2, top: 0, child: CircleAvatar(radius: 8, backgroundColor: const Color(0xFF078875), child: Text('$count', style: const TextStyle(color: Colors.white, fontSize: 9)))),
      ]);
}

class DashboardStat extends StatelessWidget {
  const DashboardStat({super.key, required this.icon, required this.value, required this.label, required this.color, required this.tint});
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final Color tint;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 100),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: const Color(0xFFE9EFED))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 35, height: 35, decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 21)),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: Color(0xFF172B3A))),
          Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF687780))),
        ]),
      );
}

class DashboardAction extends StatelessWidget {
  const DashboardAction({super.key, required this.icon, required this.label, required this.color, required this.tint, required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 3),
          child: Column(children: [
            Container(width: 52, height: 52, decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(13)), child: Icon(icon, color: color, size: 26)),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontSize: 10.5, color: Color(0xFF53616A), height: 1.2)),
          ]),
        ),
      );
}

class DashboardBottomBar extends StatelessWidget {
  const DashboardBottomBar({super.key, required this.labels, required this.icons, required this.selectedIndex, required this.onSelected, required this.centerLabel});
  final List<String> labels;
  final List<IconData> icons;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final String centerLabel;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
          decoration: BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Colors.grey.shade200)), borderRadius: const BorderRadius.vertical(top: Radius.circular(22))),
          child: Row(children: List.generate(labels.length, (i) {
            if (i == 2) {
              return Expanded(child: InkWell(
                onTap: () => onSelected(i),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 43, height: 43, decoration: const BoxDecoration(color: Color(0xFF078875), shape: BoxShape.circle), child: const Icon(Icons.add, color: Colors.white, size: 28)),
                  const SizedBox(height: 2),
                  Text(centerLabel, style: const TextStyle(fontSize: 9, color: Color(0xFF53616A))),
                ]),
              ));
            }
            final active = selectedIndex == i;
            return Expanded(child: InkWell(
              onTap: () => onSelected(i),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(icons[i], color: active ? const Color(0xFF078875) : const Color(0xFF66737A), size: 22),
                const SizedBox(height: 3),
                Text(labels[i], maxLines: 1, style: TextStyle(fontSize: 9, color: active ? const Color(0xFF078875) : const Color(0xFF66737A), fontWeight: active ? FontWeight.w700 : FontWeight.w400)),
              ]),
            ));
          })),
        ),
      );
}

void showDashboardMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating, duration: const Duration(seconds: 2)));
}
