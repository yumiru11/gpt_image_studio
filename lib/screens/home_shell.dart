import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../state/app_state.dart';
import '../widgets/motion.dart';
import 'edit_screen.dart';
import 'gallery_screen.dart';
import 'generate_screen.dart';
import 'settings_screen.dart';

/// 底部导航外壳：保留四个页面状态，并在切换时做轻量淡入过渡。
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  static const List<_Destination> _destinations = <_Destination>[
    _Destination(
      label: '生成',
      icon: Symbols.auto_awesome,
      selectedIcon: Symbols.auto_awesome_rounded,
    ),
    _Destination(
      label: '编辑',
      icon: Symbols.brush,
      selectedIcon: Symbols.brush_rounded,
    ),
    _Destination(
      label: '画廊',
      icon: Symbols.photo_library,
      selectedIcon: Symbols.photo_library_rounded,
    ),
    _Destination(
      label: '设置',
      icon: Symbols.settings,
      selectedIcon: Symbols.settings_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AnimatedSwitcher(
        duration: Motion.page,
        switchInCurve: Motion.curve,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (Widget? currentChild, List<Widget> previousChildren) =>
            Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        ),
        transitionBuilder: (Widget child, Animation<double> animation) =>
            FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.012),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: animation, curve: Motion.curve)),
            child: child,
          ),
        ),
        child: KeyedSubtree(
          key: ValueKey<int>(state.activeTab),
          child: IndexedStack(
            index: state.activeTab,
            children: const <Widget>[
              GenerateScreen(),
              EditScreen(),
              GalleryScreen(),
              SettingsScreen(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: state.activeTab,
        onDestinationSelected: state.setTab,
        backgroundColor: scheme.surface.withValues(alpha: 0.92),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 72,
        destinations: _destinations
            .map(
              (_Destination d) => NavigationDestination(
                icon: Icon(d.icon),
                selectedIcon: Icon(d.selectedIcon),
                label: d.label,
              ),
            )
            .toList(growable: false),
      ),
    );
  }
}

class _Destination {
  const _Destination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
