
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart';
import '../services/auth_service.dart';
import 'signup_screen.dart';

const Color primaryBlue = Color(0xFF303FEA);
const Color lightBlue = Color(0xFF4776F5);

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController email = TextEditingController();
  final TextEditingController pw = TextEditingController();

  bool hide = true;
  bool busy = false;
  bool isDarkMode = false;
  String? err;

  @override
  void initState() {
    super.initState();
    loadTheme();
  }
  Future<void> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    setState(() {
      isDarkMode = prefs.getBool('login_dark_mode') ?? false;
    });
  }
  Future<void> toggleTheme() async {
    setState(() {
      isDarkMode = !isDarkMode;
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('login_dark_mode', isDarkMode);
  }
  Future<void> submit() async {
    if (busy) return;

    FocusScope.of(context).unfocus();

    if (email.text.trim().isEmpty || pw.text.isEmpty) {
      setState(() {
        err = 'Enter your email and password';
      });
      return;
    }

    setState(() {
      busy = true;
      err = null;
    });

    try {
      final result = await AuthService.instance.login(
        email.text.trim(),
        pw.text,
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
  InputDecoration inputDecoration(
    String label,
    IconData icon, {
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: label,
      hintStyle: TextStyle(
        color: isDarkMode
            ? Colors.white60
            : const Color(0xFF777B8C),
      ),
      prefixIcon: Icon(
        icon,
        color: isDarkMode
            ? Colors.white70
            : const Color(0xFF55596B),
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
  Widget blueButton({
    required String label,
    required VoidCallback? onPressed,
    bool loading = false,
  }) {
    return SizedBox(
      height: 56,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [lightBlue, primaryBlue],
          ),
          borderRadius: BorderRadius.circular(17),
        ),
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(17),
            ),
          ),
          child: loading
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : Text(
                  label,
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    email.dispose();
    pw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = isDarkMode
        ? const Color(0xFF121318)
        : Colors.white;

    final textColor = isDarkMode
        ? Colors.white
        : const Color(0xFF171938);

    final secondaryTextColor = isDarkMode
        ? Colors.white70
        : const Color(0xFF55596B);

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
              constraints: const BoxConstraints(
                maxWidth: 430,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                 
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
                        color: isDarkMode
                            ? Colors.amber
                            : primaryBlue,
                        size: 28,
                      ),
                    ),
                  ),

                  appLogo(),

                  const SizedBox(height: 18),

                  Text(
                    'AI Receipt &\nInvoice Analyzer',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 27,
                      height: 1.25,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'Scan • Extract • Track • Analyze',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: secondaryTextColor,
                    ),
                  ),

                  const SizedBox(height: 42),

                  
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
                  TextField(
                    controller: pw,
                    obscureText: hide,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    style: TextStyle(color: textColor),
                    onSubmitted: (_) => submit(),
                    onChanged: (_) {
                      if (err != null) {
                        setState(() => err = null);
                      }
                    },
                    decoration: inputDecoration(
                      'Password',
                      Icons.lock_outline,
                      suffix: IconButton(
                        tooltip: hide
                            ? 'Show password'
                            : 'Hide password',
                        onPressed: () {
                          setState(() {
                            hide = !hide;
                          });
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
                  if (err != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      err!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.red,
                        fontSize: 13,
                      ),
                    ),
                  ],
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Password reset is not connected yet.',
                            ),
                          ),
                        );
                      },
                      child: const Text(
                        'Forgot Password?',
                        style: TextStyle(
                          color: primaryBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),
                  blueButton(
                    label: 'Login',
                    onPressed: busy ? null : submit,
                    loading: busy,
                  ),
                  const SizedBox(height: 27),
                  Row(
                    children: [
                      Expanded(
                        child: Divider(
                          color: isDarkMode
                              ? Colors.white24
                              : Colors.grey.shade300,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                        ),
                        child: Text(
                          'Or continue with',
                          style: TextStyle(
                            color: secondaryTextColor,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Divider(
                          color: isDarkMode
                              ? Colors.white24
                              : Colors.grey.shade300,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 19),
                  OutlinedButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Google Sign-In is not connected yet.',
                          ),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(
                        double.infinity,
                        56,
                      ),
                      backgroundColor: isDarkMode
                          ? const Color(0xFF22232D)
                          : Colors.white,
                      foregroundColor: textColor,
                      side: BorderSide(
                        color: isDarkMode
                            ? const Color(0xFF3A3B46)
                            : const Color(0xFFE9ECF5),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SvgPicture.network(
                          'https://www.gstatic.com/firebasejs/ui/2.0.0/images/auth/google.svg',
                          width: 24,
                          height: 24,
                          placeholderBuilder: (context) {
                            return const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Continue with Google',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 29),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          "Don't have an account?",
                          style: TextStyle(
                            color: secondaryTextColor,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => const SignUpScreen(),
                            ),
                          );
                        },
                        child: const Text(
                          'Sign Up',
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
