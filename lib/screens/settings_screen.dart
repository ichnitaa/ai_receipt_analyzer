import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../main.dart' show themeNotifier;
import '../l10n/strings.dart';
import '../services/auth_service.dart';
import '../services/receipt_api_service.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const SettingsScreen({
    super.key,
    this.onBack,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const Color blue = Color(0xFF5265F5);
  static const Color purple = Color(0xFF7952E8);
  static const Color muted = Color(0xFF7B849E);

  bool _showProfile = false;
  bool _darkMode = themeNotifier.value == ThemeMode.dark;
  bool _loadingProfile = true;
  bool _loadingAnalytics = true;

  String _name = 'User';
  String _email = '';
  String? _photoB64;

  int _totalReceipts = 0;
  double _totalSpending = 0;
  double _monthlySpending = 0;

  final ImagePicker _picker = ImagePicker();

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  Color get _textColor => _isDark ? Colors.white : const Color(0xFF20264A);

  Color get _pageColor =>
      _isDark ? const Color(0xFF111522) : const Color(0xFFF6F7FF);

  Color get _cardColor => _isDark ? const Color(0xFF1B2133) : Colors.white;

  @override
  void initState() {
    super.initState();

    _darkMode = themeNotifier.value == ThemeMode.dark;

    lang.addListener(_onLanguageChanged);

    _loadProfile();
    _loadAnalytics();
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

  Future<void> _loadProfile() async {
    try {
      final user = await AuthService.instance.currentUser();

      if (!mounted) return;

      setState(() {
        _name = user?.name ?? 'User';
        _email = user?.email ?? '';
        _photoB64 = user?.photoB64;
        _loadingProfile = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() => _loadingProfile = false);
      _message('Could not load profile.');
    }
  }

  Future<void> _loadAnalytics() async {
    if (mounted) {
      setState(() => _loadingAnalytics = true);
    }

    try {
      final receipts = await ReceiptApiService.instance.getReceipts();

      final now = DateTime.now();

      double total = 0;
      double month = 0;

      for (final receipt in receipts) {
        final amount = _toDouble(receipt['total_amount']);

        total += amount;

        final date = DateTime.tryParse(
          (receipt['receipt_date'] ?? receipt['created_at'] ?? '')
              .toString(),
        );

        if (date != null && date.year == now.year && date.month == now.month) {
          month += amount;
        }
      }

      if (!mounted) return;

      setState(() {
        _totalReceipts = receipts.length;
        _totalSpending = total;
        _monthlySpending = month;
        _loadingAnalytics = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() => _loadingAnalytics = false);
      _message('Could not load receipt statistics.');
    }
  }

  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();

    return double.tryParse(
          value?.toString().replaceAll(',', '') ?? '',
        ) ??
        0;
  }

  String _money(double amount) => '\$${amount.toStringAsFixed(2)}';

  ImageProvider? get _profileImage {
    final encoded = _photoB64;

    if (encoded == null || encoded.isEmpty) return null;

    try {
      return MemoryImage(base64Decode(encoded));
    } catch (_) {
      return null;
    }
  }

  Future<void> _pickImage() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 800,
      );

      if (image == null) return;

      final bytes = await image.readAsBytes();
      final encoded = base64Encode(bytes);

      await AuthService.instance.setPhoto(encoded);

      if (!mounted) return;

      setState(() => _photoB64 = encoded);
      _message('Profile photo updated.');
    } catch (_) {
      if (mounted) {
        _message('Could not select profile photo.');
      }
    }
  }

  // Saves name + email only. Username is optional and not sent from here.
  Future<void> _saveProfile(String name, String email) async {
    final error = await AuthService.instance.updateProfile(
      name: name,
      email: email, username: '',
    );

    if (!mounted) return;

    if (error != null) {
      _message(error);
      return;
    }

    setState(() {
      _name = name.trim();
      _email = email.trim().toLowerCase();
    });

    _message('Profile updated successfully.');
  }

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(t(message)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showLanguageDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(t('Select Language')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile<String>(
                value: 'en',
                groupValue: lang.value,
                title: const Text('English'),
                activeColor: blue,
                onChanged: (value) async {
                  if (value == null) return;

                  await setLang(value);

                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                  }
                },
              ),
              RadioListTile<String>(
                value: 'km',
                groupValue: lang.value,
                title: const Text('ភាសាខ្មែរ'),
                activeColor: blue,
                onChanged: (value) async {
                  if (value == null) return;

                  await setLang(value);

                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _toggleTheme(bool value) {
    setState(() => _darkMode = value);

    themeNotifier.value = value ? ThemeMode.dark : ThemeMode.light;
  }

  void _goBack() {
    if (_showProfile) {
      setState(() => _showProfile = false);
      _loadAnalytics();
      return;
    }

    if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.maybePop(context);
    }
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: _cardColor,
      borderRadius: BorderRadius.circular(22),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(
            alpha: _isDark ? 0.12 : 0.035,
          ),
          blurRadius: 16,
          offset: const Offset(0, 5),
        ),
      ],
    );
  }

  Widget _iconBox(IconData icon, Color background) {
    return Container(
      width: 47,
      height: 47,
      decoration: BoxDecoration(
        color: _isDark ? background.withValues(alpha: 0.18) : background,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Icon(icon, color: blue, size: 24),
    );
  }

  Widget _item({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    bool last = false,
  }) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 13,
            ),
            child: Row(
              children: [
                _iconBox(icon, color),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t(title),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _textColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        t(subtitle),
                        style: const TextStyle(
                          fontSize: 11,
                          color: muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: muted,
                  size: 24,
                ),
              ],
            ),
          ),
        ),
        if (!last)
          Padding(
            padding: const EdgeInsets.only(left: 75, right: 15),
            child: Divider(
              height: 1,
              color: Colors.grey.withValues(alpha: 0.12),
            ),
          ),
      ],
    );
  }

  Widget _header({
    required String title,
    required String subtitle,
    bool back = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          color: _cardColor,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: back ? _goBack : null,
            child: SizedBox(
              width: 45,
              height: 45,
              child: Icon(
                back
                    ? Icons.arrow_back_ios_new_rounded
                    : Icons.settings_outlined,
                size: 20,
                color: blue,
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t(title),
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  color: _textColor,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                t(subtitle),
                style: const TextStyle(
                  fontSize: 12,
                  color: muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageColor,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: _showProfile ? _profilePage() : _settingsPage(),
        ),
      ),
    );
  }

  Widget _settingsPage() {
    return ListView(
      key: const ValueKey('settings'),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      children: [
        _header(
          title: 'Settings',
          subtitle: 'Customize your app experience',
          back: true,
        ),
        const SizedBox(height: 28),
        Container(
          decoration: _cardDecoration(),
          child: Column(
            children: [
              _item(
                icon: Icons.person_outline_rounded,
                title: 'Account',
                subtitle: 'Profile and account settings',
                color: const Color(0xFFE2E9FF),
                onTap: () async {
                  await _loadProfile();
                  await _loadAnalytics();

                  if (mounted) {
                    setState(() => _showProfile = true);
                  }
                },
              ),
              _item(
                icon: Icons.cloud_outlined,
                title: 'Data & Sync',
                subtitle: 'Backup and restore data',
                color: const Color(0xFFEAE5FF),
                onTap: () => _showInfo(
                  'Data & Sync',
                  'Backup and restore are not connected yet.',
                ),
              ),
              _item(
                icon: Icons.picture_as_pdf_outlined,
                title: 'Export Data',
                subtitle: 'Export to PDF or Excel',
                color: const Color(0xFFF0E4FF),
                onTap: () => _showInfo(
                  'Export Data',
                  'PDF and Excel export are not connected yet.',
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    _iconBox(
                      Icons.wb_sunny_outlined,
                      const Color(0xFFF5E2FF),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t('Appearance'),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: _textColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            t('Light / Dark mode'),
                            style: const TextStyle(
                              fontSize: 11,
                              color: muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _darkMode,
                      activeColor: blue,
                      onChanged: _toggleTheme,
                    ),
                  ],
                ),
              ),
              _item(
                icon: Icons.language_rounded,
                title: 'Language',
                subtitle: lang.value == 'km' ? 'ភាសាខ្មែរ' : 'English',
                color: const Color(0xFFE0ECFF),
                onTap: _showLanguageDialog,
              ),
              _item(
                icon: Icons.info_outline_rounded,
                title: 'About',
                subtitle: 'App version and information',
                color: const Color(0xFFEDE5FF),
                last: true,
                onTap: () => _showInfo(
                  'AI Receipt & Invoice Analyzer',
                  'Version 1.0.0\n\n'
                      'Scan receipts, extract information, '
                      'and track expenses.',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: _isDark
                  ? const [
                      Color(0xFF282642),
                      Color(0xFF242C43),
                    ]
                  : const [
                      Color(0xFFECE7FF),
                      Color(0xFFF0EDFF),
                    ],
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: _isDark
                      ? const Color(0xFF383453)
                      : const Color(0xFFDAD5FF),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: const Icon(
                  Icons.support_agent_rounded,
                  size: 36,
                  color: blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t('Need Help?'),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _textColor,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      t('Check our FAQ or contact support for assistance.'),
                      style: const TextStyle(
                        fontSize: 11,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => _showInfo(
                  'Contact Support',
                  'Connect your support email or contact form here.',
                ),
                style: TextButton.styleFrom(
                  backgroundColor: _cardColor,
                  foregroundColor: blue,
                ),
                child: Text(t('Contact')),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _profilePage() {
    return ListView(
      key: const ValueKey('profile'),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      children: [
        _header(
          title: 'Profile',
          subtitle: 'Manage your personal information',
          back: true,
        ),
        const SizedBox(height: 28),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: _cardDecoration(),
          child: Column(
            children: [
              Row(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      CircleAvatar(
                        radius: 42,
                        backgroundColor: const Color(0xFFE5E8F2),
                        backgroundImage: _profileImage,
                        child: _profileImage == null
                            ? const Icon(
                                Icons.person,
                                size: 55,
                                color: Colors.white,
                              )
                            : null,
                      ),
                      Positioned(
                        right: -3,
                        bottom: -2,
                        child: Material(
                          color: blue,
                          shape: const CircleBorder(),
                          child: IconButton(
                            onPressed: _pickImage,
                            tooltip: t('Change profile photo'),
                            constraints: const BoxConstraints.tightFor(
                              width: 33,
                              height: 33,
                            ),
                            padding: EdgeInsets.zero,
                            icon: const Icon(
                              Icons.camera_alt_outlined,
                              size: 17,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: _loadingProfile
                        ? const LinearProgressIndicator()
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: _textColor,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                _email,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: muted,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: _isDark
                                      ? const Color(0xFF343052)
                                      : const Color(0xFFEDEAFF),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  t('Free Plan'),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: purple,
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Divider(
                  height: 1,
                  color: Colors.grey.withValues(alpha: 0.2),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _ProfileStat(
                      icon: Icons.description_outlined,
                      value: _loadingAnalytics ? '...' : '$_totalReceipts',
                      label: 'Total Receipts',
                    ),
                  ),
                  Expanded(
                    child: _ProfileStat(
                      icon: Icons.monetization_on_outlined,
                      value:
                          _loadingAnalytics ? '...' : _money(_totalSpending),
                      label: 'Total Spending',
                    ),
                  ),
                  Expanded(
                    child: _ProfileStat(
                      icon: Icons.calendar_month_outlined,
                      value: _loadingAnalytics
                          ? '...'
                          : _money(_monthlySpending),
                      label: 'This Month',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _loadAnalytics,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(t('Refresh statistics')),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Container(
          decoration: _cardDecoration(),
          child: Column(
            children: [
              _item(
                icon: Icons.person_outline_rounded,
                title: 'Edit Profile',
                subtitle: 'Update your name and email',
                color: const Color(0xFFE4E9FF),
                onTap: _editProfile,
              ),
              _item(
                icon: Icons.lock_outline_rounded,
                title: 'Change Password',
                subtitle: 'Update your account password',
                color: const Color(0xFFEDE5FF),
                onTap: _changePassword,
              ),
              _item(
                icon: Icons.logout_rounded,
                title: 'Log Out',
                subtitle: 'Sign out from your account',
                color: const Color(0xFFFFE7E3),
                last: true,
                onTap: _logout,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: _isDark
                  ? const [
                      Color(0xFF242D43),
                      Color(0xFF292541),
                    ]
                  : const [
                      Color(0xFFEAF2FF),
                      Color(0xFFEDE8FF),
                    ],
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.spa_outlined,
                size: 38,
                color: blue,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t('Track your expenses'),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _textColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      t('Better habits, brighter future ✨'),
                      style: const TextStyle(
                        fontSize: 11,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ================= EDIT PROFILE =================

  Future<void> _editProfile() async {
    final nameController = TextEditingController(text: _name);
    final emailController = TextEditingController(text: _email);
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t('Edit Profile')),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: t('Full name'),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? t('Enter your name')
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: t('Email'),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null ||
                        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                            .hasMatch(value.trim())) {
                      return t('Enter a valid email');
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(t('Cancel')),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: Text(t('Save')),
          ),
        ],
      ),
    );

    if (saved == true && mounted) {
      await _saveProfile(
        nameController.text.trim(),
        emailController.text.trim(),
      );
    }

    nameController.dispose();
    emailController.dispose();
  }

  // ================= CHANGE PASSWORD =================

  Future<void> _changePassword() async {
    final oldController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t('Change Password')),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: oldController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: t('Current password'),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.isEmpty
                      ? t('Enter current password')
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: newController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: t('New password'),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.length < 6
                      ? t('Use at least 6 characters')
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: confirmController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: t('Confirm new password'),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) => value != newController.text
                      ? t('Passwords do not match')
                      : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(t('Cancel')),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: Text(t('Save')),
          ),
        ],
      ),
    );

    if (saved == true && mounted) {
      final error = await AuthService.instance.changePassword(
        oldController.text,
        newController.text,
      );

      if (mounted) {
        _message(error ?? 'Password changed successfully.');
      }
    }

    oldController.dispose();
    newController.dispose();
    confirmController.dispose();
  }

  // ================= LOG OUT =================

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t('Log Out')),
        content: Text(t('Are you sure you want to log out?')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(t('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(t('Log Out')),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      await AuthService.instance.logout();

      if (!mounted) return;

      ReceiptApiService.instance.changes.value++;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => const LoginScreen(),
        ),
        (route) => false,
      );
    } catch (_) {
      if (mounted) {
        _message('Logout failed. Please try again.');
      }
    }
  }

  // ================= INFO DIALOG =================

  void _showInfo(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t(title)),
        content: Text(t(message)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(t('OK')),
          ),
        ],
      ),
    );
  }
}

// ================= PROFILE STAT =================

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final textColor = isDark ? Colors.white : const Color(0xFF20264A);

    return Column(
      children: [
        Icon(
          icon,
          size: 22,
          color: const Color(0xFF7B849E),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          t(label),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 10,
            color: Color(0xFF7B849E),
          ),
        ),
      ],
    );
  }
}