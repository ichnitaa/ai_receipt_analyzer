
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/strings.dart';
import '../services/receipt_api_service.dart';
import 'ai_analyzing_screen.dart';
import 'ai_result_screen.dart';

const Color pageBg = Color(0xFFF8F9FD);
const Color primaryBlue = Color(0xFF1683EE);

const Color _darkBg = Color(0xFF111522);
const Color _darkCard = Color(0xFF1B2133);
const Color _darkOption = Color(0xFF1E2744);
const Color _darkBorder = Color(0xFF2A3350);

class ScanReceiptScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const ScanReceiptScreen({
    super.key,
    this.onBack,
  });

  @override
  State<ScanReceiptScreen> createState() =>
      _ScanReceiptScreenState();
}

class _ScanReceiptScreenState extends State<ScanReceiptScreen> {
  final ImagePicker _picker = ImagePicker();

  XFile? _selectedImage;

  bool _isPicking = false;
  bool _isAnalyzing = false;

  bool get _dark =>
      Theme.of(context).brightness == Brightness.dark;

  Color get _bg => _dark ? _darkBg : pageBg;

  Color get _card => _dark ? _darkCard : Colors.white;

  Color get _option =>
      _dark ? _darkOption : const Color(0xFFEAF0FF);

  Color get _border =>
      _dark ? _darkBorder : const Color(0xFFE5E9F5);

  Color get _text =>
      _dark ? Colors.white : const Color(0xFF171938);

  Color get _sub =>
      _dark ? Colors.white70 : Colors.black54;

  Color get _infoIcon =>
      _dark ? Colors.white60 : const Color(0xFF64719A);

  
  @override
  void initState() {
    super.initState();
    lang.addListener(_onLanguageChanged);
  }

  @override
  void dispose() {
    lang.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    if (!mounted) return;
    setState(() {});
  }


  Future<void> _pickImage(ImageSource source) async {
    if (_isPicking || _isAnalyzing) return;

    setState(() {
      _isPicking = true;
    });

    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );

      if (!mounted || image == null) return;

      setState(() {
        _selectedImage = image;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${t('Unable to select image')}: $e',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isPicking = false;
        });
      }
    }
  }

 
  Future<void> _analyze() async {
    final XFile? image = _selectedImage;

    if (image == null || _isAnalyzing) return;

    setState(() {
      _isAnalyzing = true;
    });

    try {
      dynamic analysisResult;

   
      final bool? success = await Navigator.push<bool>(
        context,
        MaterialPageRoute<bool>(
          builder: (_) => AIAnalyzingScreen(
            imagePath: image.path,
            onComplete: () async {
              analysisResult =
                  await ReceiptApiService.instance
                      .analyzeReceipt(image);
            },
          ),
        ),
      );

      if (!mounted) return;

      if (success != true) return;

     
      if (analysisResult is! Map) {
        throw Exception(
          'The API returned no valid result.',
        );
      }

      final raw = Map<String, dynamic>.from(
        analysisResult as Map,
      );

      // Support both response formats:
      // { success: true, data: {...}, file_token: "..." }
      // { success: true, merchant_name: "...", ... }

      final Map<String, dynamic> extracted;

      if (raw['data'] is Map) {
        extracted = Map<String, dynamic>.from(
          raw['data'] as Map,
        );
      } else {
        extracted = Map<String, dynamic>.from(raw);
      }

      
      final receiptData = <String, dynamic>{
        ...extracted,
        'file_token': raw['file_token'] ??
            extracted['file_token'] ??
            '',
        'original_file_name': image.name,
      };

      
      await Navigator.push<bool>(
        context,
        MaterialPageRoute<bool>(
          builder: (_) => AiResultScreen(
            receiptData: receiptData,
          ),
        ),
      );

      if (!mounted) return;

      setState(() {
        _selectedImage = null;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst(
              'Exception: ',
              '',
            ),
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });
      }
    }
  }


  void _handleBack() {
    if (_isAnalyzing || _isPicking) return;

    if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.maybePop(context);
    }
  }

  
  Widget _optionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: _option,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: (_isPicking || _isAnalyzing) ? null : onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: double.infinity,
          height: 220,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 78,
                width: 78,
                decoration: const BoxDecoration(
                  color: primaryBlue,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 42,
                  color: Colors.white,
                ),
              ),

              const SizedBox(height: 18),

              Text(
                t(title),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: _text,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                t(subtitle),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: _sub,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  
  Widget _imagePreview() {
    final XFile? image = _selectedImage;

    if (image == null) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t('Selected Receipt'),
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: _text,
            ),
          ),

          const SizedBox(height: 14),

          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.file(
              File(image.path),
              height: 280,
              width: double.infinity,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return SizedBox(
                  height: 200,
                  child: Center(
                    child: Text(
                      t('Could not display image'),
                      style: TextStyle(color: _sub),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 10),

          Text(
            image.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              color: _sub,
            ),
          ),

          const SizedBox(height: 16),

          OutlinedButton.icon(
            onPressed: _isAnalyzing
                ? null
                : () {
                    setState(() {
                      _selectedImage = null;
                    });
                  },
            icon: const Icon(Icons.delete_outline),
            label: Text(t('Remove Image')),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              minimumSize: const Size(
                double.infinity,
                48,
              ),
            ),
          ),

          const SizedBox(height: 8),

          FilledButton.icon(
            onPressed: _isAnalyzing ? null : _analyze,
            icon: _isAnalyzing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.auto_awesome),
            label: Text(
              _isAnalyzing
                  ? t('Analyzing...')
                  : t('Use This Image'),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: primaryBlue,
              foregroundColor: Colors.white,
              minimumSize: const Size(
                double.infinity,
                52,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: _text,
          ),
          onPressed:
              (_isAnalyzing || _isPicking) ? null : _handleBack,
        ),
        title: Text(
          t('Scan Receipt'),
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: _text,
          ),
        ),
      ),

      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            const SizedBox(height: 10),

            // Camera.
            _optionCard(
              icon: Icons.camera_alt_outlined,
              title: 'Take Photo',
              subtitle: 'Use camera to capture receipt',
              onTap: () => _pickImage(ImageSource.camera),
            ),

            const SizedBox(height: 20),
            _optionCard(
              icon: Icons.image_outlined,
              title: 'Choose from Gallery',
              subtitle: 'Select an image from your device',
              onTap: () => _pickImage(ImageSource.gallery),
            ),

            if (_isPicking) ...[
              const SizedBox(height: 20),
              const Center(
                child: CircularProgressIndicator(
                  color: primaryBlue,
                ),
              ),
            ],

            if (_selectedImage != null) ...[
              const SizedBox(height: 25),
              _imagePreview(),
            ],

            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: _option,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 32,
                    color: _infoIcon,
                  ),

                  const SizedBox(width: 16),

                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          t('Supported files'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: _text,
                          ),
                        ),

                        const SizedBox(height: 5),

                        Text(
                          t(
                            'JPG, PNG and other image formats supported by the device picker.',
                          ),
                          style: TextStyle(
                            color: _sub,
                            fontSize: 13,
                          ),
                        ),
                      ],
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
