import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'screens/auth/auth_screens.dart';
import 'screens/event/event_tab.dart';
import 'screens/home/home_tab.dart';
import 'screens/mission/mission_tab.dart';
import 'screens/profile/profile_tab.dart';
import 'screens/wallet/wallet_tab.dart';
import 'services/app_repository.dart';
import 'widgets/common_widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TapBerkahApp());
}

class TapBerkahApp extends StatefulWidget {
  const TapBerkahApp({super.key});

  @override
  State<TapBerkahApp> createState() => _TapBerkahAppState();
}

class _TapBerkahAppState extends State<TapBerkahApp> {
  final AppStateNotifier _state = AppStateNotifier();

  @override
  void initState() {
    super.initState();
    _state.initialize();
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _state,
      builder: (context, _) {
        return MaterialApp(
          title: 'TapBerkah (DEMO)',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          home: !_state.isInitialized
              ? const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                )
              : (_state.currentUser == null
                  ? AuthScreen(state: _state)
                  : MainShell(state: _state)),
        );
      },
    );
  }
}

class MainShell extends StatefulWidget {
  final AppStateNotifier state;

  const MainShell({super.key, required this.state});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeTab(
        state: widget.state,
        onSwitchTab: (idx) => setState(() => _currentIndex = idx),
      ),
      MissionTab(state: widget.state),
      WalletTab(state: widget.state),
      EventTab(state: widget.state),
      ProfileTab(state: widget.state),
    ];

    return Scaffold(
      extendBody: true,
      body: Container(
        decoration: AppTheme.backgroundGradient,
        child: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _currentIndex,
            children: pages,
          ),
        ),
      ),
      bottomNavigationBar: CapsuleBottomNav(
        currentIndex: _currentIndex,
        onTap: (idx) => setState(() => _currentIndex = idx),
      ),
    );
  }
}
