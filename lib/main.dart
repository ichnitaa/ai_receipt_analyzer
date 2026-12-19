
import 'package:flutter/material.dart';

import 'l10n/strings.dart';

import 'screens/splash_screen.dart';
import 'screens/home_screen.dart';
import 'screens/scan_screen.dart';
import 'screens/history_screen.dart';
import 'screens/analytics_screen.dart';
import 'screens/settings_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadLang();

  runApp(const App());
}
const Color kBlue = Color(0xFF1E6BFF);

final ValueNotifier<ThemeMode> themeNotifier =
    ValueNotifier<ThemeMode>(ThemeMode.light);

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, mode, child) {
        return MaterialApp(
          title: 'AI Receipt & Invoice Analyzer',
          debugShowCheckedModeBanner: false,
          themeMode: mode,

          theme: ThemeData(
            brightness: Brightness.light,
            colorScheme: ColorScheme.fromSeed(
              seedColor: kBlue,
              brightness: Brightness.light,
            ),
            useMaterial3: true,
            scaffoldBackgroundColor:
                const Color(0xFFF5F8FF),
            cardColor: Colors.white,
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFFF5F8FF),
              surfaceTintColor: Colors.transparent,
              elevation: 0,
            ),
            navigationBarTheme:
                const NavigationBarThemeData(
              backgroundColor: Colors.white,
              indicatorColor: Color(0xFFDCE7FF),
            ),
          ),
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: kBlue,
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
            scaffoldBackgroundColor:
                const Color(0xFF121318),
            cardColor: const Color(0xFF1C1D24),
            appBarTheme: const AppBarTheme(
              surfaceTintColor: Colors.transparent,
              elevation: 0,
            ),
            navigationBarTheme:
                const NavigationBarThemeData(
              backgroundColor: Color(0xFF1C1D24),
              indicatorColor: Color(0xFF303F70),
            ),
          ),

          routes: {
            '/home': (context) => const Shell(),
          },

          home: const SplashScreen(),
        );
      },
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int i = 0;

  void _goToScan() {
    _selectPage(1);
  }

  void _goToHome() {
    _selectPage(0);
  }

  void _goToHistory() {
    _selectPage(2);
  }
  // ignore: unused_element
  void _goToAnalytics() {
    _selectPage(3);
  }

  // ignore: unused_element
  void _goToSettings() {
    _selectPage(4);
  }
  void _selectPage(int index) {
    if (index < 0 || index >= 5) return;

    if (i == index) return;

    setState(() {
      i = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        onScan: _goToScan,
        onHistory: _goToHistory,
      ),

      ScanReceiptScreen(
        onBack: _goToHome,
      ),

      HistoryScreen(
        onBack: _goToHome,
      ),

      AnalyticsScreen(
        onBack: _goToHome,
      ),

      SettingsScreen(
        onBack: _goToHome,
      ),
    ];

    // Listen for language changes.
    return ValueListenableBuilder<String>(
      valueListenable: lang,
      builder: (context, language, child) {
        return Scaffold(
          body: SafeArea(
            child: IndexedStack(
              index: i,
              children: pages,
            ),
          ),

          // BOTTOM NAVIGATION
          bottomNavigationBar: NavigationBar(
            selectedIndex: i,
            onDestinationSelected: _selectPage,
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home),
                label: t('Home'),
              ),

              NavigationDestination(
                icon: const Icon(
                  Icons.document_scanner_outlined,
                ),
                selectedIcon: const Icon(
                  Icons.document_scanner,
                ),
                label: t('Scan'),
              ),

              NavigationDestination(
                icon: const Icon(Icons.history),
                selectedIcon: const Icon(Icons.history),
                label: t('History'),
              ),

              NavigationDestination(
                icon: const Icon(
                  Icons.bar_chart_outlined,
                ),
                selectedIcon: const Icon(
                  Icons.bar_chart,
                ),
                label: t('Analytics'),
              ),

              NavigationDestination(
                icon: const Icon(
                  Icons.settings_outlined,
                ),
                selectedIcon: const Icon(
                  Icons.settings,
                ),
                label: t('Settings'),
              ),
            ],
          ),
        );
      },
    );
  }
}
