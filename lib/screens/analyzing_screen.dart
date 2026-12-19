
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/strings.dart';
import '../services/receipt_api_service.dart';

const Color aiBlue = Color(0xFF3154EE);
const Color aiPurple = Color(0xFF7944E8);

class AnalyzingScreen extends StatefulWidget {
  final XFile image;

  const AnalyzingScreen({
    super.key,
    required this.image,
  });

  @override
  State<AnalyzingScreen> createState() =>
      _AnalyzingScreenState();
}

class _AnalyzingScreenState extends State<AnalyzingScreen> {
  double progress = 0.05;

  String? error;

  Timer? _timer;

  bool _isRunning = false;

  final List<String> steps = [
    'Processing image...',
    'Reading text (OCR)...',
    'Extracting receipt data...',
    'Structuring information...',
  ];

  @override
  void initState() {
    super.initState();

    lang.addListener(_onLanguageChanged);

    _run();
  }

  void _onLanguageChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    lang.removeListener(_onLanguageChanged);
    _timer?.cancel();

    super.dispose();
  }

  void _startProgressTimer() {
    _timer?.cancel();

    _timer = Timer.periodic(
      const Duration(milliseconds: 400),
      (_) {
        if (!mounted || error != null || !_isRunning) {
          return;
        }

        setState(() {
          progress = (progress + 0.03).clamp(0.0, 0.9);
        });
      },
    );
  }

  Future<void> _run() async {
    if (_isRunning) return;

    _isRunning = true;

    _timer?.cancel();

    setState(() {
      error = null;
      progress = 0.05;
    });

    _startProgressTimer();

    try {
      final dynamic result =
          await ReceiptApiService.instance.analyzeReceipt(
        widget.image,
      );

      if (!mounted) return;

      _timer?.cancel();

      setState(() {
        progress = 1.0;
      });

      await Future.delayed(
        const Duration(milliseconds: 300),
      );

      if (!mounted) return;
      Navigator.pop(context, result);
    } catch (e) {
      if (!mounted) return;

      _timer?.cancel();

      setState(() {
        error = e.toString().replaceFirst(
          'Exception: ',
          '',
        );
      });
    } finally {
      _isRunning = false;
    }
  }

  Widget _buildStep(int index) {
    final bool completed =
        progress >= (index + 1) / steps.length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        children: [
          Icon(
            completed
                ? Icons.check_circle
                : Icons.check_circle_outline,
            color: completed
                ? const Color(0xFF4776F5)
                : Colors.grey.shade400,
            size: 29,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              t(steps[index]),
              style: const TextStyle(
                fontSize: 16,
                color: Color(0xFF30344A),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFDECEC),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        error ?? '',
        style: const TextStyle(
          color: Color(0xFFB3261E),
        ),
      ),
    );
  }

  Widget _buildAiLogo() {
    return Center(
      child: Container(
        height: 140,
        width: 140,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [aiPurple, aiBlue],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: aiPurple.withOpacity(0.25),
              blurRadius: 24,
              spreadRadius: 4,
            ),
          ],
        ),
        child: const Center(
          child: Text(
            'AI',
            style: TextStyle(
              fontSize: 53,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgress() {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 11,
            backgroundColor: const Color(0xFFE6EAF8),
            valueColor:
                const AlwaysStoppedAnimation<Color>(
              aiBlue,
            ),
          ),
        ),
        const SizedBox(height: 17),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              t('Analyzing...'),
              style: const TextStyle(
                fontSize: 17,
                color: Color(0xFF555B70),
              ),
            ),
            Text(
              '${(progress * 100).round()}%',
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: aiBlue,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRetryButton() {
    return SizedBox(
      height: 54,
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _isRunning ? null : _run,
        icon: const Icon(Icons.refresh),
        label: Text(
          t('Try Again'),
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: aiBlue,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool failed = error != null;

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFE),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 25,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),

              IconButton(
                onPressed: _isRunning
                    ? null
                    : () => Navigator.pop(context),
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                ),
              ),

              const SizedBox(height: 25),

              Center(
                child: Text(
                  failed
                      ? t('Analysis failed')
                      : t('Analyzing with AI'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF171938),
                  ),
                ),
              ),

              const SizedBox(height: 48),

              _buildAiLogo(),

              const SizedBox(height: 48),

              if (failed)
                _buildError()
              else
                ...List.generate(
                  steps.length,
                  (index) => _buildStep(index),
                ),

              const Spacer(),

              if (!failed)
                _buildProgress()
              else
                _buildRetryButton(),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
