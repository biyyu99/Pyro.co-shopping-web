import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

void showSnack(BuildContext context, String message, {bool isError = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: isError ? const Color(0xFFFCA5A5) : const Color(0xFF86EFAC),
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? AppColors.primaryDark : AppColors.textPrimary,
        duration: const Duration(seconds: 3),
      ),
    );
}

class PyroLogo extends StatelessWidget {
  final double fontSize;
  final bool light;

  const PyroLogo({super.key, this.fontSize = 22, this.light = false});

  @override
  Widget build(BuildContext context) {
    final textColor = light ? Colors.white : AppColors.textPrimary;
    final dotColor = light ? const Color(0xFFFFB4BC) : AppColors.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: fontSize * 0.42,
          height: fontSize * 0.42,
          decoration: BoxDecoration(
            color: dotColor,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'PYRO.CO',
          style: AppTheme.displayFont(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: textColor,
            letterSpacing: 1.8,
          ),
        ),
      ],
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    switch (status) {
      case 'Selesai':
        bg = AppColors.successBg;
        fg = AppColors.success;
        break;
      case 'Dikirim':
        bg = AppColors.infoBg;
        fg = AppColors.info;
        break;
      case 'Diproses':
        bg = AppColors.warningBg;
        fg = AppColors.warning;
        break;
      case 'Dibatalkan':
        bg = AppColors.errorBg;
        fg = AppColors.error;
        break;
      case 'Menunggu Pembayaran':
      default:
        bg = AppColors.roseTint;
        fg = AppColors.primary;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.2)),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: fg,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class ProductImage extends StatelessWidget {
  final String? url;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  const ProductImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(8);
    final hasUrl = url != null && url!.trim().isNotEmpty;

    return ClipRRect(
      borderRadius: radius,
      child: Container(
        width: width,
        height: height,
        color: AppColors.surfaceAlt,
        child: hasUrl
            ? Image.network(
                url!,
                width: width,
                height: height,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.8,
                        color: AppColors.primary,
                      ),
                    ),
                  );
                },
                errorBuilder: (context, error, stack) => const Center(
                  child: Icon(
                    Icons.image_outlined,
                    color: AppColors.textMuted,
                    size: 32,
                  ),
                ),
              )
            : const Center(
                child: Icon(
                  Icons.shopping_bag_outlined,
                  color: AppColors.textMuted,
                  size: 32,
                ),
              ),
      ),
    );
  }
}

Future<bool> showAuthDialog(BuildContext context, AppState appState) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => _AuthDialog(appState: appState),
  );
  return result ?? false;
}

class _AuthDialog extends StatefulWidget {
  final AppState appState;

  const _AuthDialog({required this.appState});

  @override
  State<_AuthDialog> createState() => _AuthDialogState();
}

class _AuthDialogState extends State<_AuthDialog> {
  bool _isLogin = true;
  bool _loading = false;
  bool _obscure = true;
  String _selectedRole = 'PEMBELI';
  String? _error;

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _alamatCtrl = TextEditingController();
  final _hpCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _alamatCtrl.dispose();
    _hpCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      String msg;
      if (_isLogin) {
        msg = await widget.appState.login(
          _emailCtrl.text.trim(),
          _passCtrl.text,
        );
      } else {
        msg = await widget.appState.register(
          name: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text,
          role: _selectedRole,
          alamat: _selectedRole == 'PEMBELI' ? _alamatCtrl.text.trim() : null,
          noHp: _hpCtrl.text.trim(),
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
      showSnack(context, msg);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _fillDemo(String email, String password) {
    setState(() {
      _isLogin = true;
      _emailCtrl.text = email;
      _passCtrl.text = password;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.appState.locale;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const PyroLogo(fontSize: 18),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      icon: const Icon(Icons.close, size: 20),
                      splashRadius: 20,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  _isLogin
                      ? l.tr('Selamat Datang Kembali', 'Welcome Back')
                      : l.tr('Buat Akun Baru', 'Create Account'),
                  style: AppTheme.displayFont(fontSize: 26),
                ),
                const SizedBox(height: 6),
                Text(
                  _isLogin
                      ? l.tr(
                          'Masuk untuk mengakses keranjang dan pesanan Anda.',
                          'Sign in to access your cart and orders.',
                        )
                      : l.tr(
                          'Pilih peran akun Anda untuk mendaftar di Pyro.co.',
                          'Choose your account role to register at Pyro.co.',
                        ),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 20),
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.errorBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (!_isLogin) ...[
                  Text(
                    l.tr('Daftar Sebagai:', 'Register As:'),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: SizedBox(
                            width: double.infinity,
                            child: Text(
                              l.tr('Pembeli', 'Buyer'),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          selected: _selectedRole == 'PEMBELI',
                          onSelected: (_) =>
                              setState(() => _selectedRole = 'PEMBELI'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ChoiceChip(
                          label: SizedBox(
                            width: double.infinity,
                            child: Text(
                              l.tr('Admin Penjual', 'Seller Admin'),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          selected: _selectedRole == 'ADMIN',
                          onSelected: (_) =>
                              setState(() => _selectedRole = 'ADMIN'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: InputDecoration(
                      labelText: l.tr('Nama Lengkap', 'Full Name'),
                      prefixIcon: const Icon(Icons.person_outline, size: 19),
                    ),
                    validator: (v) => (v == null || v.trim().length < 2)
                        ? l.tr(
                            'Nama minimal 2 karakter',
                            'Name must be at least 2 characters',
                          )
                        : null,
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.mail_outline, size: 19),
                  ),
                  validator: (v) => (v == null || !v.contains('@'))
                      ? l.tr('Masukkan email yang valid', 'Enter a valid email')
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passCtrl,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline, size: 19),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 19,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  validator: (v) => (v == null || v.length < 6)
                      ? l.tr(
                          'Password minimal 6 karakter',
                          'Password must be at least 6 characters',
                        )
                      : null,
                ),
                if (!_isLogin) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _hpCtrl,
                    decoration: InputDecoration(
                      labelText: l.tr('No. HP (Opsional)', 'Phone (Optional)'),
                      prefixIcon: const Icon(Icons.phone_outlined, size: 19),
                    ),
                  ),
                  if (_selectedRole == 'PEMBELI') ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _alamatCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: l.tr(
                          'Alamat Pengiriman (Opsional)',
                          'Shipping Address (Optional)',
                        ),
                        prefixIcon:
                            const Icon(Icons.location_on_outlined, size: 19),
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _isLogin
                              ? l.tr('Masuk', 'Sign In')
                              : l.tr('Daftar Sekarang', 'Register'),
                        ),
                ),
                if (_isLogin) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.roseTint,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.roseBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.tr('Akun Demo Cepat:', 'Quick Demo Accounts:'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            ActionChip(
                              label: Text(l.tr('Pembeli Demo', 'Demo Buyer')),
                              labelStyle: const TextStyle(
                                fontSize: 12,
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                              backgroundColor: Colors.white,
                              side: const BorderSide(color: AppColors.roseBorder),
                              onPressed: () =>
                                  _fillDemo('pembeli@pyro.co', 'user123'),
                            ),
                            ActionChip(
                              label: Text(l.tr('Admin Demo', 'Demo Admin')),
                              labelStyle: const TextStyle(
                                fontSize: 12,
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w600,
                              ),
                              backgroundColor: Colors.white,
                              side: const BorderSide(color: AppColors.roseBorder),
                              onPressed: () =>
                                  _fillDemo('admin@pyro.co', 'admin123'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _isLogin
                          ? l.tr('Belum punya akun?', 'Don\'t have an account?')
                          : l.tr(
                              'Sudah punya akun?',
                              'Already have an account?',
                            ),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _isLogin = !_isLogin;
                        _error = null;
                        _nameCtrl.clear();
                        _emailCtrl.clear();
                        _passCtrl.clear();
                        _alamatCtrl.clear();
                        _hpCtrl.clear();
                        _formKey.currentState?.reset();
                      }),
                      child: Text(
                        _isLogin
                            ? l.tr('Daftar', 'Register')
                            : l.tr('Masuk', 'Sign In'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
