// lib/features/profile/profile_screen.dart

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/route_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../shared/widgets/app_snackbar.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  final _picker = ImagePicker();

  // Photo upload state
  File?      _imageFile;
  Uint8List? _imageBytes;
  String?    _imageFileName;
  bool       _uploadingPhoto = false;

  // Edit info state
  final _infoFormKey = GlobalKey<FormState>();
  final _nameCtrl    = TextEditingController();
  final _userCtrl    = TextEditingController();
  bool  _savingInfo  = false;

  // Change password state
  final _passFormKey    = GlobalKey<FormState>();
  final _currPassCtrl   = TextEditingController();
  final _newPassCtrl    = TextEditingController();
  final _confPassCtrl   = TextEditingController();
  bool  _obsOld         = true;
  bool  _obsNew         = true;
  bool  _obsConf        = true;
  bool  _savingPass     = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AuthProvider>().user;
      if (user != null) {
        _nameCtrl.text = user.name;
        _userCtrl.text = user.username;
      }
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _nameCtrl.dispose();
    _userCtrl.dispose();
    _currPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confPassCtrl.dispose();
    super.dispose();
  }

  String? get _token => context.read<AuthProvider>().authToken;

  // ── Pick image ──────────────────────────────────────────────
  Future<void> _pickPhoto() async {
    final picked = await _picker.pickImage(
        source: ImageSource.gallery, imageQuality: 80);
    if (picked == null) return;
    if (kIsWeb) {
      final bytes = await picked.readAsBytes();
      setState(() { _imageBytes = bytes; _imageFileName = picked.name; });
    } else {
      setState(() { _imageFile = File(picked.path); });
    }
  }

  // ── Upload photo ────────────────────────────────────────────
  Future<void> _uploadPhoto() async {
    if (_imageFile == null && _imageBytes == null) return;
    setState(() => _uploadingPhoto = true);
    final result = await context.read<AuthProvider>().updatePhoto(
          imageFile:  _imageFile,
          imageBytes: _imageBytes,
          fileName:   _imageFileName,
        );
    if (!mounted) return;
    setState(() {
      _uploadingPhoto = false;
      if (result.success) { _imageFile = null; _imageBytes = null; }
    });
    AppSnackbar.show(context, result.message,
        isSuccess: result.success, isError: !result.success);
  }

  // ── Save info ───────────────────────────────────────────────
  Future<void> _saveInfo() async {
    if (!_infoFormKey.currentState!.validate()) return;
    setState(() => _savingInfo = true);
    final result = await context.read<AuthProvider>().updateInfo(
          name: _nameCtrl.text.trim(), username: _userCtrl.text.trim());
    if (!mounted) return;
    setState(() => _savingInfo = false);
    AppSnackbar.show(context, result.message,
        isSuccess: result.success, isError: !result.success);
  }

  // ── Change password ─────────────────────────────────────────
  Future<void> _changePassword() async {
    if (!_passFormKey.currentState!.validate()) return;
    setState(() => _savingPass = true);
    final result = await context.read<AuthProvider>().updatePassword(
          currentPassword: _currPassCtrl.text,
          newPassword:     _newPassCtrl.text,
        );
    if (!mounted) return;
    setState(() => _savingPass = false);
    AppSnackbar.show(context, result.message,
        isSuccess: result.success, isError: !result.success);
    if (result.success) {
      _currPassCtrl.clear();
      _newPassCtrl.clear();
      _confPassCtrl.clear();
    }
  }

  // ── Logout ──────────────────────────────────────────────────
  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Keluar'),
        content: const Text('Yakin ingin keluar dari akun?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorRose),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    await context.read<AuthProvider>().logout();
    if (mounted) context.go(RouteConstants.login);
  }

  @override
  Widget build(BuildContext context) {
    final auth    = context.watch<AuthProvider>();
    final themeP  = context.watch<ThemeProvider>();
    final user    = auth.user;

    // Preview image
    Widget avatarChild;
    if (_imageBytes != null) {
      avatarChild = Image.memory(_imageBytes!, fit: BoxFit.cover);
    } else if (_imageFile != null) {
      avatarChild = Image.file(_imageFile!, fit: BoxFit.cover);
    } else if (user?.urlPhoto != null && user!.urlPhoto!.isNotEmpty) {
      avatarChild = Image.network(user.urlPhoto!, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              const Icon(Icons.person_rounded, size: 50, color: Colors.white));
    } else {
      avatarChild = const Icon(Icons.person_rounded, size: 50, color: Colors.white);
    }

    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: AppTheme.primaryLight,
            title: const Text('Profil', style: TextStyle(color: Colors.white)),
            actions: [
              IconButton(
                icon: Icon(themeP.isDark
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
                    color: Colors.white),
                onPressed: themeP.toggleTheme,
              ),
              IconButton(
                icon: const Icon(Icons.logout_rounded, color: Colors.white),
                onPressed: _logout,
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.lavender, AppTheme.primaryLight, AppTheme.sky],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 60),
                    // Avatar
                    Stack(
                      children: [
                        Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.15),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ClipOval(child: avatarChild),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: _pickPhoto,
                            child: Container(
                              width: 30,
                              height: 30,
                              decoration: const BoxDecoration(
                                color: AppTheme.peach,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.camera_alt_rounded,
                                  color: Colors.white, size: 16),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (user != null) ...[
                      Text(
                        user.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                        ),
                      ),
                      Text(
                        '@${user.username}',
                        style:
                            TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 14),
                      ),
                    ],
                    if (_imageFile != null || _imageBytes != null) ...[
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        onPressed: _uploadingPhoto ? null : _uploadPhoto,
                        icon: _uploadingPhoto
                            ? const SizedBox(
                                width: 16, height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.upload_rounded, size: 16),
                        label: Text(_uploadingPhoto ? 'Uploading...' : 'Upload Foto'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppTheme.primaryDark,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          textStyle: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            bottom: TabBar(
              controller: _tabCtrl,
              indicatorColor: Colors.white,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              indicatorWeight: 3,
              tabs: const [
                Tab(text: 'Info Akun'),
                Tab(text: 'Kata Sandi'),
                Tab(text: 'Pengaturan'),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabCtrl,
          children: [
            _EditInfoTab(
              formKey:   _infoFormKey,
              nameCtrl:  _nameCtrl,
              userCtrl:  _userCtrl,
              saving:    _savingInfo,
              onSave:    _saveInfo,
            ),
            _ChangePasswordTab(
              formKey:     _passFormKey,
              currCtrl:    _currPassCtrl,
              newCtrl:     _newPassCtrl,
              confCtrl:    _confPassCtrl,
              obsOld:      _obsOld,
              obsNew:      _obsNew,
              obsConf:     _obsConf,
              saving:      _savingPass,
              onToggleOld: () => setState(() => _obsOld = !_obsOld),
              onToggleNew: () => setState(() => _obsNew = !_obsNew),
              onToggleConf:() => setState(() => _obsConf = !_obsConf),
              onSave:      _changePassword,
            ),
            _SettingsTab(onLogout: _logout),
          ],
        ),
      ),
    );
  }
}

// ── Edit Info Tab ─────────────────────────────────────────────
class _EditInfoTab extends StatelessWidget {
  const _EditInfoTab({
    required this.formKey,
    required this.nameCtrl,
    required this.userCtrl,
    required this.saving,
    required this.onSave,
  });
  final GlobalKey<FormState> formKey;
  final TextEditingController nameCtrl, userCtrl;
  final bool saving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SectionHeader(icon: Icons.person_outline_rounded, label: 'Edit Informasi Akun'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                      color: AppTheme.lavender.withOpacity(0.15),
                      blurRadius: 14,
                      offset: const Offset(0, 4)),
                ],
              ),
              child: Column(
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nama Lengkap',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Nama wajib diisi' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: userCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Username',
                      prefixIcon: Icon(Icons.alternate_email_rounded),
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Username wajib diisi' : null,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: saving ? null : onSave,
                      icon: saving
                          ? const SizedBox(
                              width: 18, height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.save_rounded, size: 20),
                      label: Text(saving ? 'Menyimpan...' : 'Simpan Perubahan'),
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

// ── Change Password Tab ───────────────────────────────────────
class _ChangePasswordTab extends StatelessWidget {
  const _ChangePasswordTab({
    required this.formKey,
    required this.currCtrl,
    required this.newCtrl,
    required this.confCtrl,
    required this.obsOld,
    required this.obsNew,
    required this.obsConf,
    required this.saving,
    required this.onToggleOld,
    required this.onToggleNew,
    required this.onToggleConf,
    required this.onSave,
  });
  final GlobalKey<FormState> formKey;
  final TextEditingController currCtrl, newCtrl, confCtrl;
  final bool obsOld, obsNew, obsConf, saving;
  final VoidCallback onToggleOld, onToggleNew, onToggleConf, onSave;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SectionHeader(
                icon: Icons.lock_outline_rounded, label: 'Ubah Kata Sandi'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                      color: AppTheme.blush.withOpacity(0.15),
                      blurRadius: 14,
                      offset: const Offset(0, 4)),
                ],
              ),
              child: Column(
                children: [
                  _PassField(
                    ctrl: currCtrl,
                    label: 'Kata Sandi Saat Ini',
                    obscure: obsOld,
                    onToggle: onToggleOld,
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 14),
                  _PassField(
                    ctrl: newCtrl,
                    label: 'Kata Sandi Baru',
                    obscure: obsNew,
                    onToggle: onToggleNew,
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Wajib diisi';
                      if (v.length < 6) return 'Minimal 6 karakter';
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  _PassField(
                    ctrl: confCtrl,
                    label: 'Konfirmasi Kata Sandi Baru',
                    obscure: obsConf,
                    onToggle: onToggleConf,
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Wajib diisi';
                      if (v != newCtrl.text) return 'Kata sandi tidak cocok';
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: saving ? null : onSave,
                      icon: saving
                          ? const SizedBox(
                              width: 18, height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.lock_reset_rounded, size: 20),
                      label: Text(saving ? 'Menyimpan...' : 'Ubah Kata Sandi'),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.blush),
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

// ── Settings Tab ──────────────────────────────────────────────
class _SettingsTab extends StatelessWidget {
  const _SettingsTab({required this.onLogout});
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final themeP = context.watch<ThemeProvider>();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionHeader(
              icon: Icons.settings_outlined, label: 'Pengaturan Aplikasi'),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                    color: AppTheme.lavender.withOpacity(0.15),
                    blurRadius: 14,
                    offset: const Offset(0, 4)),
              ],
            ),
            child: Column(
              children: [
                _SettingTile(
                  icon: themeP.isDark
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                  label: 'Mode Gelap',
                  trailing: Switch(
                    value: themeP.isDark,
                    onChanged: (_) => themeP.toggleTheme(),
                    activeColor: AppTheme.primaryLight,
                  ),
                  color: AppTheme.lavender,
                ),
                const Divider(height: 1, indent: 60),
                _SettingTile(
                  icon: Icons.info_outline_rounded,
                  label: 'Versi Aplikasi',
                  trailing: const Text('1.0.0',
                      style: TextStyle(
                          color: AppTheme.onSurfaceMuted, fontSize: 13)),
                  color: AppTheme.sky,
                ),
                const Divider(height: 1, indent: 60),
                _SettingTile(
                  icon: Icons.logout_rounded,
                  label: 'Keluar',
                  color: AppTheme.errorRose,
                  onTap: onLogout,
                  textColor: AppTheme.errorRose,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.primaryDark),
        const SizedBox(width: 8),
        Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: AppTheme.onSurface)),
      ],
    );
  }
}

class _PassField extends StatelessWidget {
  const _PassField({
    required this.ctrl,
    required this.label,
    required this.obscure,
    required this.onToggle,
    required this.validator,
  });
  final TextEditingController ctrl;
  final String label;
  final bool obscure;
  final VoidCallback onToggle;
  final FormFieldValidator<String> validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: ctrl,
      obscureText: obscure,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline_rounded),
        suffixIcon: IconButton(
          icon: Icon(obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined),
          onPressed: onToggle,
        ),
      ),
      validator: validator,
    );
  }
}

class _SettingTile extends StatelessWidget {
  const _SettingTile({
    required this.icon,
    required this.label,
    required this.color,
    this.trailing,
    this.onTap,
    this.textColor,
  });
  final IconData    icon;
  final String      label;
  final Color       color;
  final Widget?     trailing;
  final VoidCallback? onTap;
  final Color?      textColor;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: textColor ?? AppTheme.onSurface,
                ),
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}
