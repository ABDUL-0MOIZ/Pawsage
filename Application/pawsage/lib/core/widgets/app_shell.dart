import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

class ShellNavItem {
  const ShellNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

/// Bottom navigation wali screen: 4 tabs + beech mein bada action button.
/// tabs aur items dono 4-4 hon (left 2, right 2).
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.tabs,
    this.index,
    this.onSelect,
    required this.items,
    required this.centerLabel,
    required this.onCenterTap,
    this.centerIcon = Icons.add,
  });

  final int? index;
  final ValueChanged<int>? onSelect;
  final List<Widget> tabs;
  final List<ShellNavItem> items;
  final String centerLabel;
  final IconData centerIcon;
  final VoidCallback onCenterTap;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _localIndex = 0;
  int get _index => widget.index ?? _localIndex;

  Widget _navItem(int i) {
    final item = widget.items[i];
    final selected = _index == i;
    final color = selected ? AppColors.primary : AppColors.textHint;

    return Expanded(
      child: InkWell(
        onTap: () {
          if (widget.onSelect != null) {
            widget.onSelect!(i);
          } else {
            setState(() => _localIndex = i);
          }
        },
        child: Semantics(
          button: true,
          selected: selected,
          label: item.label,
          child: ExcludeSemantics(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(selected ? item.activeIcon : item.icon,
                    color: color, size: 26),
                const SizedBox(height: 2),
                Text(
                  item.label,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: color,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: widget.index == null ? IndexedStack(index: _index, children: widget.tabs) : widget.tabs[_index],
      floatingActionButton: FloatingActionButton(
        onPressed: widget.onCenterTap,
        tooltip: widget.centerLabel,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 3,
        shape: const CircleBorder(),
        child: Icon(widget.centerIcon, size: 30),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        padding: EdgeInsets.zero,
        height: 72,
        child: Row(
          children: [
            _navItem(0),
            _navItem(1),
            Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    widget.centerLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
            _navItem(2),
            _navItem(3),
          ],
        ),
      ),
    );
  }
}

