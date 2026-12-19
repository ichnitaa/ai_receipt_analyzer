
import 'package:ai_receipt_analyzer/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart';
import 'login_screen.dart';

const Color primaryBlue = Color(0xFF303FEA);
const Color lightBlue = Color(0xFF4776F5);

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final TextEditingController name = TextEditingController();
  final TextEditingController email = TextEditingController();
  final TextEditingController pw = TextEditingController();
  final TextEditingController pw2 = TextEditingController();

  bool hide = true;
  bool hideConfirm = true;
  bool busy = false;
  bool isDarkMode = false;
  String? err;

  @override
  void initState() {
    super.initState();
    loadTheme();
  }

  // Load saved theme
  Future<void> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    setState(() {
      isDarkMode = prefs.getBool('login_dark_mode') ?? false;
    });
  }

  //  Light / Dark Mode
  Future<void> toggleTheme() async {
    setState(() {
      isDarkMode = !isDarkMode;
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('login_dark_mode', isDarkMode);
  }

  // App logo
  Widget appLogo() {
    return SizedBox(
      height: 82,
      child: Center(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Icon(
              Icons.document_scanner_outlined,
              size: 72,
              color: primaryBlue,
            ),
            Positioned(
              right: -8,
              bottom: 0,
              child: Container(
                width: 31,
                height: 31,
                decoration: const BoxDecoration(
                  color: Color(0xFF4935D5),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Text(
                  'AI',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Text field decoration
  InputDecoration inputDecoration(
    String label,
    IconData icon, {
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: label,
      hintStyle: TextStyle(
        color: isDarkMode ? Colors.white60 : const Color(0xFF777B8C),
      ),
      prefixIcon: Icon(
        icon,
        color: isDarkMode ? Colors.white70 : const Color(0xFF55596B),
      ),
      suffixIcon: suffix,
      filled: true,
      fillColor: isDarkMode
          ? const Color(0xFF22232D)
          : const Color(0xFFF8F9FD),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 19,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(
          color: isDarkMode
              ? const Color(0xFF3A3B46)
              : const Color(0xFFE9ECF5),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(
          color: primaryBlue,
          width: 1.4,
        ),
      ),
    );
  }

  // Register account
  Future<void> submit() async {
    if (busy) return;

    FocusScope.of(context).unfocus();

    String? validationError;

    if (name.text.trim().isEmpty) {
      validationError = 'Enter your full name';
    } else if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
        .hasMatch(email.text.trim())) {
      validationError = 'Enter a valid email';
    } else if (pw.text.length < 6) {
      validationError = 'Password must be at least 6 characters';
    } else if (pw.text != pw2.text) {
      validationError = 'Passwords do not match';
    }

    if (validationError != null) {
      setState(() {
        err = validationError;
      });
      return;
    }

    setState(() {
      busy = true;
      err = null;
    });

    try {
      final result = await AuthService.instance.register(
        name: name.text.trim(),
        email: email.text.trim(),
        password: pw.text,
      );

      if (!mounted) return;

      if (result != null) {
        setState(() {
          err = result;
        });
        return;
      }

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute<void>(
          builder: (_) => const Shell(),
        ),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        err = '$e';
      });
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    pw.dispose();
    pw2.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bgColor =
        isDarkMode ? const Color(0xFF121318) : Colors.white;

    final textColor =
        isDarkMode ? Colors.white : const Color(0xFF171938);

    final secondaryTextColor =
        isDarkMode ? Colors.white70 : Colors.grey.shade700;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 28,
              vertical: 20,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Light / Dark Mode
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      tooltip: isDarkMode
                          ? 'Switch to Light Mode'
                          : 'Switch to Dark Mode',
                      onPressed: toggleTheme,
                      icon: Icon(
                        isDarkMode
                            ? Icons.light_mode_rounded
                            : Icons.dark_mode_rounded,
                        color: isDarkMode ? Colors.amber : primaryBlue,
                        size: 28,
                      ),
                    ),
                  ),

                  appLogo(),

                  const SizedBox(height: 20),

                  // Title
                  Text(
                    'Create Account',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Create an account to get started',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: secondaryTextColor,
                    ),
                  ),

                  const SizedBox(height: 35),

                  // Full Name
                  TextField(
                    controller: name,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    style: TextStyle(color: textColor),
                    onChanged: (_) {
                      if (err != null) {
                        setState(() => err = null);
                      }
                    },
                    decoration: inputDecoration(
                      'Full Name',
                      Icons.person_outline,
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Email
                  TextField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    style: TextStyle(color: textColor),
                    onChanged: (_) {
                      if (err != null) {
                        setState(() => err = null);
                      }
                    },
                    decoration: inputDecoration(
                      'Email',
                      Icons.email_outlined,
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Password
                  TextField(
                    controller: pw,
                    obscureText: hide,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newPassword],
                    style: TextStyle(color: textColor),
                    onChanged: (_) {
                      if (err != null) {
                        setState(() => err = null);
                      }
                    },
                    decoration: inputDecoration(
                      'Password',
                      Icons.lock_outline,
                      suffix: IconButton(
                        tooltip: hide ? 'Show password' : 'Hide password',
                        onPressed: () {
                          setState(() => hide = !hide);
                        },
                        icon: Icon(
                          hide
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: secondaryTextColor,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Confirm Password
                  TextField(
                    controller: pw2,
                    obscureText: hideConfirm,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.newPassword],
                    style: TextStyle(color: textColor),
                    onSubmitted: (_) => submit(),
                    onChanged: (_) {
                      if (err != null) {
                        setState(() => err = null);
                      }
                    },
                    decoration: inputDecoration(
                      'Confirm Password',
                      Icons.lock_outline,
                      suffix: IconButton(
                        tooltip: hideConfirm
                            ? 'Show password'
                            : 'Hide password',
                        onPressed: () {
                          setState(() {
                            hideConfirm = !hideConfirm;
                          });
                        },
                        icon: Icon(
                          hideConfirm
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: secondaryTextColor,
                        ),
                      ),
                    ),
                  ),

                  // Error message
                  if (err != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      err!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.red,
                        fontSize: 13,
                      ),
                    ),
                  ],

                  const SizedBox(height: 28),

                  // Sign Up button
                  SizedBox(
                    height: 56,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [lightBlue, primaryBlue],
                        ),
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: FilledButton(
                        onPressed: busy ? null : submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          disabledBackgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(17),
                          ),
                        ),
                        child: busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Sign Up',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Login link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          'Already have an account?',
                          style: TextStyle(
                            color: secondaryTextColor,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => const LoginScreen(),
                            ),
                          );
                        },
                        child: const Text(
                          'Login',
                          style: TextStyle(
                            color: primaryBlue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 15),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
