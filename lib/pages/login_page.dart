// File: lib/pages/login_page.dart
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/transaction_provider.dart';
import 'main_page.dart';

const _loginInk = Color(0xFF19342C);
const _loginGreen = Color(0xFF08745F);
const _loginMuted = Color(0xFF73827B);

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passController = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _hidePassword = true;
  String? _loginError;
  String? _selectedDemoName;
  String? _selectedDemoRole;

  @override
  void dispose() {
    _emailController.dispose();
    _passController.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _fillDemoAccount({
    required String email,
    required String name,
    required String role,
  }) {
    setState(() {
      _emailController.text = email;
      _passController.text = '123456';
      _selectedDemoName = name;
      _selectedDemoRole = role;
      _loginError = null;
    });
  }

  Future<void> _navigateAfterLogin() async {
    final auth = context.read<AuthProvider>();
    final txProvider = context.read<TransactionProvider>();
    if (auth.currentEmployee == null) return;

    await txProvider.initForEmployee(auth.currentEmployee!);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const MainPage()),
    );
  }

  Future<void> _handleEmailLogin() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loginError = null);

    final auth = context.read<AuthProvider>();
    try {
      final success = await auth.loginWithEmail(
        email: _emailController.text.trim(),
        password: _passController.text.trim(),
        demoName: _selectedDemoName,
        demoRole: _selectedDemoRole,
      );
      if (!mounted) return;
      if (success) {
        await _navigateAfterLogin();
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _loginError = switch (e.code) {
          'invalid-email' => 'Format email tidak valid.',
          'wrong-password' ||
          'invalid-credential' =>
            'Email atau password salah (minimal 6 karakter).',
          'user-not-found' =>
            'Akun belum terdaftar. Gunakan tombol demo atau Masuk dengan Google.',
          _ => 'Gagal masuk: ${e.message ?? e.code}',
        };
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loginError = 'Terjadi kesalahan koneksi Firebase.');
    }
  }

  Future<void> _handleGoogleLogin() async {
    setState(() => _loginError = null);
    final chosenRole = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Hak Akses Akun Google',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
        ),
        content: const Text(
          'Jika akun Google ini baru pertama kali masuk, peran apa yang ingin Anda gunakan?',
          style: TextStyle(fontSize: 13),
        ),
        actions: [
          OutlinedButton.icon(
            onPressed: () => Navigator.pop(ctx, 'kasir'),
            icon: const Icon(Icons.point_of_sale),
            label: const Text('Kasir'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, 'pemilik'),
            style: FilledButton.styleFrom(backgroundColor: _loginGreen),
            icon: const Icon(Icons.admin_panel_settings_outlined),
            label: const Text('Pemilik Toko'),
          ),
        ],
      ),
    );
    if (chosenRole == null || !mounted) return;

    final auth = context.read<AuthProvider>();
    try {
      final success = await auth.loginWithGoogle(
        selectedRoleForNewUser: chosenRole,
      );
      if (!mounted) return;
      if (success) {
        await _navigateAfterLogin();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loginError =
            'Login Google dibatalkan atau gagal: ${e.toString().replaceFirst('Exception: ', '')}';
      });
    }
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: const Color(0xFF819088), size: 20),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: const Color(0xFFF6F8F7),
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFFE7EEEA)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFF55A58F), width: 1.5),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F5),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF075E4D), Color(0xFF159477)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        color: Colors.white,
                        size: 36,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Center(
                    child: Text(
                      'KASIR SWALAYAN CLOUD',
                      style: TextStyle(
                        color: _loginGreen,
                        fontSize: 10,
                        letterSpacing: 2,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Masuk ke Sistem POS',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _loginInk,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Terhubung ke Firebase Authentication & Cloud Firestore',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _loginMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFFE7EEEA)),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) {
                              _selectedDemoName = null;
                              _selectedDemoRole = null;
                            },
                            onFieldSubmitted: (_) =>
                                _passwordFocus.requestFocus(),
                            decoration: _inputDecoration(
                              label: 'Email',
                              hint: 'contoh: kasir@toko.com',
                              icon: Icons.email_outlined,
                            ),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Email wajib diisi'
                                : null,
                          ),
                          const SizedBox(height: 13),
                          TextFormField(
                            controller: _passController,
                            focusNode: _passwordFocus,
                            obscureText: _hidePassword,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) =>
                                auth.isLoading ? null : _handleEmailLogin(),
                            decoration: _inputDecoration(
                              label: 'Password',
                              hint: 'Minimal 6 karakter',
                              icon: Icons.lock_outline_rounded,
                              suffixIcon: IconButton(
                                onPressed: () => setState(
                                  () => _hidePassword = !_hidePassword,
                                ),
                                icon: Icon(
                                  _hidePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 19,
                                  color: const Color(0xFF819088),
                                ),
                              ),
                            ),
                            validator: (v) => v == null || v.isEmpty
                                ? 'Password wajib diisi'
                                : null,
                          ),
                          if (_loginError != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(11),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF0EB),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Text(
                                _loginError!,
                                style: const TextStyle(
                                  color: Color(0xFF9D493B),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 50,
                            child: FilledButton(
                              onPressed:
                                  auth.isLoading ? null : _handleEmailLogin,
                              style: FilledButton.styleFrom(
                                backgroundColor: _loginGreen,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              child: auth.isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.4,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Masuk dengan Email',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Row(
                            children: [
                              Expanded(child: Divider()),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 10),
                                child: Text(
                                  'atau',
                                  style: TextStyle(
                                    color: _loginMuted,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              Expanded(child: Divider()),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 50,
                            child: OutlinedButton.icon(
                              onPressed:
                                  auth.isLoading ? null : _handleGoogleLogin,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _loginInk,
                                side: const BorderSide(
                                  color: Color(0xFFD5E0DB),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              icon: const Icon(
                                Icons.g_mobiledata_rounded,
                                size: 28,
                                color: Color(0xFFDB4437),
                              ),
                              label: const Text(
                                'Masuk dengan Google',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 15),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF4EF),
                      borderRadius: BorderRadius.circular(19),
                      border: Border.all(color: const Color(0xFFD9EAE1)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.verified_user_outlined,
                              color: _loginGreen,
                              size: 17,
                            ),
                            SizedBox(width: 7),
                            Text(
                              'Akun Demo Hak Akses',
                              style: TextStyle(
                                color: _loginInk,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Spacer(),
                            Text(
                              'ketuk untuk isi',
                              style: TextStyle(
                                color: _loginMuted,
                                fontSize: 9,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _fillDemoAccount(
                                  email: 'kasir@toko.com',
                                  name: 'Budi (Kasir)',
                                  role: 'kasir',
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: _loginGreen,
                                  side: const BorderSide(
                                    color: Color(0xFFD1E3DA),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  'Kasir',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _fillDemoAccount(
                                  email: 'pemilik@toko.com',
                                  name: 'Adwin (Pemilik)',
                                  role: 'pemilik',
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF1D4ED8),
                                  side: const BorderSide(
                                    color: Color(0xFFBFDBFE),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  'Pemilik Toko',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}