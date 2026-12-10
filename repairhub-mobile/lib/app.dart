import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/customer/customer_shell.dart';
import 'screens/splash/splash_screen.dart';
import 'state/repairhub_store.dart';

class RepairHubApp extends StatefulWidget {
  const RepairHubApp({
    super.key,
    this.store,
  });

  final RepairHubStore? store;

  @override
  State<RepairHubApp> createState() => _RepairHubAppState();
}

class _RepairHubAppState extends State<RepairHubApp> {
  late final RepairHubStore _store;
  late final bool _ownsStore;

  @override
  void initState() {
    super.initState();
    _ownsStore = widget.store == null;
    _store = widget.store ?? RepairHubStore.live();
  }

  @override
  void dispose() {
    if (_ownsStore) {
      _store.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RepairHub',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: AnimatedBuilder(
        animation: _store,
        builder: (BuildContext context, _) {
          if (_store.isInitializing) {
            return const AppSplashScreen();
          }
          if (!_store.isAuthenticated) {
            return AuthScreen(store: _store);
          }
          return _store.isAdmin
              ? AdminShell(store: _store)
              : CustomerShell(store: _store);
        },
      ),
    );
  }
}
