import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/theme/app_colors.dart';

/// The signed-in shell with the four primary destinations matching UX design:
/// Home, Letters, Memories, More
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.white,
          border: Border(top: BorderSide(color: AppColors.border, width: 0.8)),
          boxShadow: [
            BoxShadow(
              color: Color(0x0C5E2A34),
              blurRadius: 16,
              offset: Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            backgroundColor: AppColors.white,
            indicatorColor: AppColors.blush,
            onDestinationSelected: (index) {
              navigationShell.goBranch(
                index,
                initialLocation: index == navigationShell.currentIndex,
              );
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(
                  Icons.home_rounded,
                  color: AppColors.burgundy,
                ),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.mail_outline_rounded),
                selectedIcon: Icon(
                  Icons.mail_rounded,
                  color: AppColors.burgundy,
                ),
                label: 'Letters',
              ),

              NavigationDestination(
                icon: Icon(Icons.favorite_border_rounded),
                selectedIcon: Icon(
                  Icons.favorite_rounded,
                  color: AppColors.burgundy,
                ),
                label: 'Requests',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(
                  Icons.person_rounded,
                  color: AppColors.burgundy,
                ),
                label: 'Account',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
