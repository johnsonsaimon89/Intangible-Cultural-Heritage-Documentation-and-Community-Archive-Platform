import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/notifications/presentation/notifications_screen.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _showFab = true;

  @override
  Widget build(BuildContext context) {
    final path = GoRouterState.of(context).matchedLocation;
    final unreadCount = ref.watch(unreadNotifCountProvider).maybeWhen(
      data: (c) => c,
      orElse: () => 0,
    );
    final items = [
      const _NavItem('Home', Icons.home, Icons.home, '/'),
      const _NavItem('Explore', Icons.explore, Icons.explore, '/archive'),
      const _NavItem('Profile', Icons.person, Icons.person, '/profile'),
    ];

    Widget notifBell() => Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          icon: const Icon(Icons.notifications_outlined),
          tooltip: 'Notifications',
          onPressed: () => context.push('/notifications'),
        ),
        if (unreadCount > 0)
          Positioned(
            right: 6,
            top: 6,
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.secondary,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  unreadCount > 9 ? '9+' : '$unreadCount',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSecondary,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    final currentIndex = items.indexWhere((item) => item.path == path);
    final selectedIndex = currentIndex != -1 ? currentIndex : 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        final body = wide 
            ? Row(
                children: [
                  NavigationRail(
                    extended: constraints.maxWidth >= 1100,
                    selectedIndex: selectedIndex,
                    onDestinationSelected: (index) => context.go(items[index].path),
                    leading: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: notifBell(),
                    ),
                    destinations: [
                      for (final item in items)
                        NavigationRailDestination(
                          icon: Icon(item.icon),
                          label: Text(item.label),
                        ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: widget.child),
                ],
              )
            : widget.child;

        return Scaffold(
          body: NotificationListener<UserScrollNotification>(
            onNotification: (notification) {
              if (notification.direction == ScrollDirection.forward) {
                if (!_showFab) setState(() => _showFab = true);
              } else if (notification.direction == ScrollDirection.reverse) {
                if (_showFab) setState(() => _showFab = false);
              }
              return true;
            },
            child: body,
          ),
          floatingActionButton: AnimatedSlide(
            duration: const Duration(milliseconds: 300),
            offset: _showFab ? Offset.zero : const Offset(0, 2),
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 300),
              opacity: _showFab ? 1 : 0,
              child: FloatingActionButton(
                onPressed: () => context.push('/upload'),
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: const Icon(Icons.add, size: 28),
              ),
            ),
          ),
          bottomNavigationBar: !wide ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Divider(height: 1),
              NavigationBar(
                selectedIndex: selectedIndex,
                onDestinationSelected: (index) {
                  context.go(items[index].path);
                },
                labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
                height: 64,
                destinations: [
                  for (final item in items)
                    NavigationDestination(icon: Icon(item.icon), selectedIcon: Icon(item.activeIcon), label: item.label),
                ],
              ),
            ],
          ) : null,
        );
      },
    );
  }
}

class _NavItem {
  const _NavItem(this.label, this.icon, this.activeIcon, this.path);

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String path;
}
