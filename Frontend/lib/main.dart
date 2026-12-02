import 'package:flutter/material.dart';
import 'screens/account_screen.dart';
import 'screens/admin_screen.dart';
import 'screens/storefront_screen.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';
import 'widgets/cart_drawer.dart';
import 'widgets/common_widgets.dart';
import 'widgets/navbar.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PyroCoApp());
}

class PyroCoApp extends StatefulWidget {
  const PyroCoApp({super.key});

  @override
  State<PyroCoApp> createState() => _PyroCoAppState();
}

class _PyroCoAppState extends State<PyroCoApp> {
  final AppState _appState = AppState();

  @override
  void initState() {
    super.initState();
    _appState.init();
  }

  @override
  void dispose() {
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pyro.co',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: AnimatedBuilder(
        animation: _appState,
        builder: (context, _) {
          if (!_appState.isInitialized) {
            return const Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PyroLogo(fontSize: 28),
                    SizedBox(height: 18),
                    SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          Widget body;
          if (_appState.isAdmin) {
            body = AdminScreen(appState: _appState);
          } else {
            switch (_appState.activeSection) {
              case AppSection.account:
                body = _appState.isAuthenticated
                    ? AccountScreen(appState: _appState)
                    : StorefrontScreen(appState: _appState);
                break;
              case AppSection.admin:
              case AppSection.storefront:
                body = StorefrontScreen(appState: _appState);
                break;
            }
          }

          return Scaffold(
            body: Column(
              children: [
                PyroNavbar(
                  appState: _appState,
                  onOpenCart: () => showCartDrawer(context, _appState),
                ),
                Expanded(child: body),
              ],
            ),
          );
        },
      ),
    );
  }
}
