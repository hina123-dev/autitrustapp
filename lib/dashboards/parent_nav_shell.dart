import 'package:autitrustapp/dashboards/parent_chatlistscreen.dart';
import 'package:flutter/material.dart';

import 'package:autitrustapp/core/themes/app_colors.dart';
import 'package:autitrustapp/dashboards/parent_dashboard.dart';
import 'package:autitrustapp/dashboards/progress_tracking.dart';
import 'package:autitrustapp/dashboards/list_of_doctors.dart';
import 'package:autitrustapp/dashboards/theropy_Screen.dart';

class ParentNavShell extends StatefulWidget {
  const ParentNavShell({super.key});

  @override
  State<ParentNavShell> createState() => _ParentNavShellState();
}

class _ParentNavShellState extends State<ParentNavShell> {
  int _selectedIndex = 0;

  // This key changes whenever Progress tab is opened.
  // It forces ProgressScreen to load fresh Firestore data.
  int _progressRefreshKey = 0;

  final List<_NavItem> _items = const [
    _NavItem(Icons.home_rounded),
    _NavItem(Icons.show_chart_rounded),
    _NavItem(Icons.calendar_month_rounded),
    _NavItem(Icons.menu_book_rounded),
    _NavItem(Icons.chat_bubble_rounded),
  ];

  void _changeTab(int index) {
    setState(() {
      _selectedIndex = index;

      if (index == 1) {
        _progressRefreshKey++;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final List<Widget> screens = [
      ParentDashboard(onTabChange: _changeTab),

      ProgressScreen(
        key: ValueKey('progress_$_progressRefreshKey'),
        onTabChange: _changeTab,
      ),

      DoctorSelectionScreen(onTabChange: _changeTab),
      TherapyScreen(onTabChange: _changeTab),
      ParentChatListScreen(onTabChange: _changeTab),
    ];

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _selectedIndex,
        children: screens,
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(18, 0, 18, 10),
        child: Container(
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: isDark
                  ? Colors.white.withOpacity(0.08)
                  : AppColors.lightCardBorder,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.28 : 0.10),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: List.generate(_items.length, (index) {
              final item = _items[index];
              final isSelected = _selectedIndex == index;

              return Expanded(
                child: _IconOnlyNavItem(
                  icon: item.icon,
                  isSelected: isSelected,
                  isDark: isDark,
                  onTap: () => _changeTab(index),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _IconOnlyNavItem extends StatefulWidget {
  final IconData icon;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  const _IconOnlyNavItem({
    required this.icon,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  @override
  State<_IconOnlyNavItem> createState() => _IconOnlyNavItemState();
}

class _IconOnlyNavItemState extends State<_IconOnlyNavItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.isSelected;
    final inactiveColor = widget.isDark ? Colors.white60 : Colors.blueGrey;

    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) {
        setState(() {
          _pressed = true;
        });
      },
      onTapCancel: () {
        setState(() {
          _pressed = false;
        });
      },
      onTapUp: (_) {
        Future.delayed(const Duration(milliseconds: 100), () {
          if (mounted) {
            setState(() {
              _pressed = false;
            });
          }
        });
      },
      child: AnimatedScale(
        scale: _pressed ? 0.90 : 1,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          height: 44,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.medicalTeal.withOpacity(
              widget.isDark ? 0.22 : 0.13,
            )
                : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              height: selected ? 38 : 34,
              width: selected ? 38 : 34,
              decoration: BoxDecoration(
                color: selected ? AppColors.medicalTeal : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Icon(
                widget.icon,
                size: selected ? 22 : 23,
                color: selected ? Colors.white : inactiveColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;

  const _NavItem(this.icon);
}