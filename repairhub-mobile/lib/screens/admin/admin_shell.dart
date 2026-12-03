import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../state/repairhub_store.dart';
import '../shared/profile_screen.dart';
import 'admin_all_services_screen.dart';
import 'admin_queue_screen.dart';
import 'admin_services_screen.dart';

class AdminShell extends StatelessWidget {
  const AdminShell({
    super.key,
    required this.store,
  });

  final RepairHubStore store;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (BuildContext context, _) {
        final int currentIndex = store.adminTabIndex.clamp(0, 3);

        return Scaffold(
          backgroundColor: AppColors.paper,
          body: IndexedStack(
            index: currentIndex,
            children: [
              AdminQueueScreen(store: store),
              AdminAllServicesScreen(store: store),
              AdminServicesScreen(store: store),
              ProfileScreen(store: store),
            ],
          ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: AppColors.hairline, width: 1),
              ),
            ),
            child: NavigationBar(
              selectedIndex: currentIndex,
              animationDuration: AppTheme.navAnimationDuration(context),
              onDestinationSelected: (idx) => store.setAdminTab(idx),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.inbox_rounded),
                  label: 'ANTREAN',
                ),
                NavigationDestination(
                  icon: Icon(Icons.handyman_rounded),
                  label: 'SERVIS',
                ),
                NavigationDestination(
                  icon: Icon(Icons.inventory_2_rounded),
                  label: 'LAYANAN',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_rounded),
                  label: 'PROFIL',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
