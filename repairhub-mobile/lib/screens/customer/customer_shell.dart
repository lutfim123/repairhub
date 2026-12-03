import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../state/repairhub_store.dart';
import '../shared/profile_screen.dart';
import 'customer_home_screen.dart';
import 'customer_services_screen.dart';
import 'customer_tickets_screen.dart';

class CustomerShell extends StatelessWidget {
  const CustomerShell({
    super.key,
    required this.store,
  });

  final RepairHubStore store;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (BuildContext context, _) {
        final int currentIndex = store.customerTabIndex.clamp(0, 3);

        return Scaffold(
          backgroundColor: AppColors.paper,
          body: IndexedStack(
            index: currentIndex,
            children: [
              CustomerHomeScreen(store: store),
              CustomerServicesScreen(store: store),
              CustomerTicketsScreen(store: store),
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
              onDestinationSelected: (idx) => store.setCustomerTab(idx),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_rounded),
                  label: 'BERANDA',
                ),
                NavigationDestination(
                  icon: Icon(Icons.build_rounded),
                  label: 'LAYANAN',
                ),
                NavigationDestination(
                  icon: Icon(Icons.receipt_long_rounded),
                  label: 'SERVIS SAYA',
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
