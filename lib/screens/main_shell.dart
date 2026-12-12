import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import 'challenges_screen.dart';
import 'home_screen.dart';
import 'journey_screen.dart';
import 'profile_screen.dart';
import 'tasbeeh_screen.dart';

/// الهيكل الرئيسي: شريط تنقّل سفلي بخمسة أقسام.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'الرئيسية'),
    (Icons.emoji_events_outlined, Icons.emoji_events_rounded, 'التحديات'),
    (Icons.route_outlined, Icons.route_rounded, 'رحلتي'),
    (Icons.blur_circular_outlined, Icons.blur_circular_rounded, 'التسبيح'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'حسابي'),
  ];

  // تُبنى الصفحات كسولاً وتبقى محفوظة الحالة
  final List<Widget?> _pages = List<Widget?>.filled(5, null);

  Widget _page(int i) {
    return _pages[i] ??= switch (i) {
      0 => const HomeScreen(),
      1 => const ChallengesScreen(),
      2 => const JourneyScreen(),
      3 => const TasbeehScreen(),
      _ => const ProfileScreen(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    _page(_index);

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _index,
        children: [
          for (var i = 0; i < 5; i++) _pages[i] ?? const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: z.card,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: z.border),
            boxShadow: [
              BoxShadow(color: z.shadow, blurRadius: 24, offset: const Offset(0, 8)),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: _NavItem(
                    icon: _items[i].$1,
                    activeIcon: _items[i].$2,
                    label: _items[i].$3,
                    selected: i == _index,
                    onTap: () {
                      if (i == _index) return;
                      HapticFeedback.selectionClick();
                      setState(() => _index = i);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? z.primary.withOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(selected ? activeIcon : icon,
                color: selected ? z.primary : z.subtext, size: 24),
            const SizedBox(height: 3),
            Text(label,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
                    color: selected ? z.primary : z.subtext)),
          ],
        ),
      ),
    );
  }
}
