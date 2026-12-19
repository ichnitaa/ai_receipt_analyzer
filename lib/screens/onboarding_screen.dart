
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}
class _OnboardingScreenState extends State<OnboardingScreen> {
  static const Color _blue = Color(0xFF2F5BEA);

  final PageController _ctrl = PageController();
  int _page = 0;

  static const List<(String, String)> _pages = [
    (
      'Turn Receipts into\nSmart Data',
      'Scan your receipts and let AI extract, organize, and analyze the information for you.',
    ),
    (
      'AI Does the\nTyping',
      'OCR and AI read the merchant, date, items, tax and total in seconds.',
    ),
    (
      'Track Your\nSpending',
      'See monthly trends and category breakdowns at a glance.',
    ),
    (
      'Export Your\nReports',
      'Export your receipts to CSV and keep records organized.',
    ),
  ];
  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seenOnboarding', true);

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => const LoginScreen(),
      ),
    );
  }
  Widget _dot(double size, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _blue.withOpacity(opacity),
        shape: BoxShape.circle,
      ),
    );
  }
  Widget _bar(double width) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Container(
        width: width,
        height: 6,
        decoration: BoxDecoration(
          color: const Color(0xFF9DB2F0),
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
  }
  Widget _illustration() {
    return SizedBox(
      width: 270,
      height: 270,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 250,
            height: 250,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFDDE6FF),
                  Color(0xFFB4C4F5),
                ],
              ),
            ),
          ),
          Positioned(
            top: 26,
            left: 40,
            child: _dot(14, 0.45),
          ),
          Positioned(
            top: 34,
            right: 30,
            child: _dot(10, 0.35),
          ),
          Positioned(
            bottom: 40,
            right: 24,
            child: _dot(12, 0.35),
          ),
          Positioned(
            left: 18,
            bottom: 36,
            child: Column(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDDE6FF),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  width: 44,
                  height: 90,
                  decoration: BoxDecoration(
                    color: _blue,
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: 38,
            top: 28,
            child: Transform.rotate(
              angle: 0.12,
              child: Container(
                width: 128,
                height: 205,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: _blue,
                    width: 6,
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _bar(40),
                      _bar(70),
                      _bar(60),
                      _bar(70),
                      _bar(45),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final bool last = _page == _pages.length - 1;
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FF),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _ctrl,
                itemCount: _pages.length,
                onPageChanged: (index) {
                  setState(() => _page = index);
                },
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _illustration(),
                        const SizedBox(height: 34),
                        Text(
                          _pages[index].$1,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF111827),
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _pages[index].$2,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFF4B5563),
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _pages.length,
                (index) => Container(
                  margin: const EdgeInsets.all(4),
                  width: index == _page ? 9 : 7,
                  height: index == _page ? 9 : 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: index == _page
                        ? _blue
                        : const Color(0xFFCBD5E1),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: _finish,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFE6ECFF),
                        foregroundColor: _blue,
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Skip',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        if (last) {
                          _finish();
                        } else {
                          _ctrl.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOut,
                          );
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: _blue,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        last ? 'Start' : 'Next',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
