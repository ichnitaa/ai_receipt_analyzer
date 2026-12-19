
import 'package:flutter/material.dart';
import '../l10n/strings.dart';

class AIAnalyzingScreen extends StatefulWidget {
  final String imagePath;
  final Future<void> Function()? onComplete;

  const AIAnalyzingScreen({
    super.key,
    required this.imagePath,
    this.onComplete,
  });

  @override
  State<AIAnalyzingScreen> createState() =>
      _AIAnalyzingScreenState();
}

class _AIAnalyzingScreenState extends State<AIAnalyzingScreen> {
  static const Color primaryBlue = Color(0xFF304FFE);

  double _progress = 0;
  int _currentStep = 0;

  bool _completed = false;
  bool _failed = false;

  final List<String> _steps = [
    'Processing image...',
    'Reading text (OCR)...',
    'Extracting receipt data...',
    'Structuring information...',
  ];

  bool get _dark =>
      Theme.of(context).brightness == Brightness.dark;

  Color get _bg =>
      _dark ? const Color(0xFF111522) : Colors.white;

  Color get _title =>
      _dark ? Colors.white : const Color(0xFF171938);

  Color get _body =>
      _dark ? Colors.white : const Color(0xFF303044);

  Color get _accent =>
      _dark ? const Color(0xFF8FA8FF) : primaryBlue;

  Color get _pending =>
      _dark
          ? const Color(0xFF3A4260)
          : const Color(0xFFD1D5E8);

  Color get _track =>
      _dark
          ? const Color(0xFF2A3350)
          : const Color(0xFFE8EAF5);

  Color get _glow =>
      _dark
          ? const Color(0xFF1E1A36)
          : const Color(0xFFF7F3FF);

  @override
  void initState() {
    super.initState();

    lang.addListener(_onLanguageChanged);

    _startAnalyzing();
  }

  void _onLanguageChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    lang.removeListener(_onLanguageChanged);
    super.dispose();
  }

  Future<void> _startAnalyzing() async {
    try {
      const progressValues = [
        0.25,
        0.50,
        0.70,
        0.85,
      ];

      for (int i = 0; i < _steps.length; i++) {
        await Future.delayed(
          const Duration(milliseconds: 650),
        );

        if (!mounted) return;

        setState(() {
          _currentStep = i + 1;
          _progress = progressValues[i];
        });
      }

      if (widget.onComplete != null) {
        await widget.onComplete!();
      } else {
        await Future.delayed(
          const Duration(milliseconds: 1800),
        );
      }

      if (!mounted) return;

      setState(() {
        _progress = 1;
        _completed = true;
      });
    } catch (error, stackTrace) {
      debugPrint('AI analysis error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _failed = true;
      });
    }
  }

  Widget _pin({
    required double width,
    required double height,
    double? top,
    double? bottom,
    double? left,
    double? right,
  }) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFFB4A3FF),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }

  Widget _buildAIChip() {
    return SizedBox(
      width: 210,
      height: 210,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _glow,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF8065FF)
                      .withOpacity(_dark ? 0.22 : 0.10),
                  blurRadius: 25,
                  spreadRadius: 5,
                ),
              ],
            ),
          ),

          ...List.generate(4, (index) {
            final double x = 72.0 + index * 22;

            return _pin(
              width: 7,
              height: 23,
              top: 18,
              left: x,
            );
          }),

          ...List.generate(4, (index) {
            final double x = 72.0 + index * 22;

            return _pin(
              width: 7,
              height: 23,
              bottom: 18,
              left: x,
            );
          }),

          ...List.generate(4, (index) {
            final double y = 72.0 + index * 22;

            return _pin(
              width: 23,
              height: 7,
              left: 18,
              top: y,
            );
          }),

          ...List.generate(4, (index) {
            final double y = 72.0 + index * 22;

            return _pin(
              width: 23,
              height: 7,
              right: 18,
              top: y,
            );
          }),

          Container(
            width: 132,
            height: 132,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF8868FF),
                  Color(0xFF4225DC),
                ],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: const Color(0xFF9A83FF),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF5135DF)
                      .withOpacity(0.25),
                  blurRadius: 20,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: const Center(
              child: Text(
                'AI',
                style: TextStyle(
                  fontSize: 49,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep(int index) {
    final bool done = index < _currentStep;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        children: [
          Icon(
            done
                ? Icons.check_circle
                : Icons.radio_button_unchecked,
            size: 30,
            color: done ? _accent : _pending,
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Text(
              t(_steps[index]),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _body,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int percentage = (_progress * 100).round();

    return PopScope(
      canPop: _completed || _failed,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _bg,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            onPressed: _completed || _failed
                ? () => Navigator.pop(context, !_failed)
                : null,
            icon: Icon(
              Icons.arrow_back_ios_new,
              color: _title,
            ),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 500,
              ),
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 27,
                  vertical: 12,
                ),
                children: [
                  Text(
                    t('Analyzing with AI'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                      color: _title,
                    ),
                  ),

                  const SizedBox(height: 32),

                  Center(
                    child: _buildAIChip(),
                  ),

                  const SizedBox(height: 34),

                  ...List.generate(
                    _steps.length,
                    (index) => _buildStep(index),
                  ),

                  const SizedBox(height: 25),

                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: LinearProgressIndicator(
                      value: _progress,
                      minHeight: 12,
                      backgroundColor: _track,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(
                        _accent,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          _failed
                              ? t('Analysis failed')
                              : _completed
                                  ? t('Analysis complete!')
                                  : t('Analyzing...'),
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: _body,
                          ),
                        ),
                      ),
                      Text(
                        '$percentage%',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: _accent,
                        ),
                      ),
                    ],
                  ),

                  if (_completed || _failed) ...[
                    const SizedBox(height: 28),

                    SizedBox(
                      height: 52,
                      child: FilledButton(
                        onPressed: () {
                          Navigator.pop(
                            context,
                            !_failed,
                          );
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: primaryBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          _failed
                              ? t('Back and Try Again')
                              : t('Continue'),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
