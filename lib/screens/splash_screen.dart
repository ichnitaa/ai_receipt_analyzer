
import 'package:flutter/material.dart';
import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => const OnboardingScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF1E6BFF),
              Color(0xFF7048E8),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 150,
                  height: 150,
                  child: CustomPaint(
                    painter: ScanLogoPainter(),
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  'AI Receipt &\nInvoice Analyzer',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 29,
                    fontWeight: FontWeight.bold,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Scan · Extract · Track · Analyze',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 36),
                const SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ScanLogoPainter extends CustomPainter {
  const ScanLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final whitePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = Colors.white.withOpacity(0.14)
      ..style = PaintingStyle.fill;

    final outerRect = Rect.fromLTWH(
      size.width * 0.08,
      size.height * 0.08,
      size.width * 0.84,
      size.height * 0.84,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        outerRect,
        const Radius.circular(30),
      ),
      fillPaint,
    );

    const cornerLength = 24.0;

    final left = size.width * 0.16;
    final top = size.height * 0.16;
    final right = size.width * 0.84;
    final bottom = size.height * 0.84;

    final corners = Path()
      ..moveTo(left + cornerLength, top)
      ..lineTo(left, top)
      ..lineTo(left, top + cornerLength)
      ..moveTo(right - cornerLength, top)
      ..lineTo(right, top)
      ..lineTo(right, top + cornerLength)
      ..moveTo(left, bottom - cornerLength)
      ..lineTo(left, bottom)
      ..lineTo(left + cornerLength, bottom)
      ..moveTo(right - cornerLength, bottom)
      ..lineTo(right, bottom)
      ..lineTo(right, bottom - cornerLength);

    canvas.drawPath(corners, whitePaint);

    final receipt = Path()
      ..moveTo(size.width * 0.37, size.height * 0.27)
      ..lineTo(size.width * 0.63, size.height * 0.27)
      ..lineTo(size.width * 0.63, size.height * 0.69)
      ..lineTo(size.width * 0.58, size.height * 0.65)
      ..lineTo(size.width * 0.53, size.height * 0.69)
      ..lineTo(size.width * 0.48, size.height * 0.65)
      ..lineTo(size.width * 0.43, size.height * 0.69)
      ..lineTo(size.width * 0.37, size.height * 0.65)
      ..close();

    canvas.drawPath(
      receipt,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill,
    );

    final linePaint = Paint()
      ..color = const Color(0xFF3567D9)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(size.width * 0.42, size.height * 0.38),
      Offset(size.width * 0.58, size.height * 0.38),
      linePaint,
    );

    canvas.drawLine(
      Offset(size.width * 0.42, size.height * 0.46),
      Offset(size.width * 0.56, size.height * 0.46),
      linePaint,
    );

    canvas.drawLine(
      Offset(size.width * 0.42, size.height * 0.54),
      Offset(size.width * 0.53, size.height * 0.54),
      linePaint,
    );

    final badgeCenter = Offset(
      size.width * 0.69,
      size.height * 0.68,
    );

    canvas.drawCircle(
      badgeCenter,
      size.width * 0.13,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill,
    );

    final textPainter = TextPainter(
      text: const TextSpan(
        text: 'AI',
        style: TextStyle(
          color: Color(0xFF3567D9),
          fontSize: 15,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    textPainter.paint(
      canvas,
      Offset(
        badgeCenter.dx - textPainter.width / 2,
        badgeCenter.dy - textPainter.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant ScanLogoPainter oldDelegate) {
    return false;
  }
}
