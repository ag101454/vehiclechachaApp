import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/user_provider.dart';
import '../../theme/app_theme.dart';

class UserAuthScreen extends StatefulWidget {
  const UserAuthScreen({super.key});

  @override
  State<UserAuthScreen> createState() => _UserAuthScreenState();
}

class _UserAuthScreenState extends State<UserAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _isLogin = true;
  bool _loading = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      final user = context.read<UserProvider>();
      if (_isLogin) {
        await user.login(_emailCtrl.text.trim(), _passCtrl.text.trim());
      } else {
        await user.register(_nameCtrl.text.trim(), _emailCtrl.text.trim(), _passCtrl.text.trim());
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        String errorMsg = e.toString();
        if (errorMsg.contains('email-already-in-use')) {
          errorMsg = 'This email is already part of the family. Please login.';
          setState(() => _isLogin = true);
        } else if (errorMsg.contains('wrong-password') || errorMsg.contains('user-not-found')) {
          errorMsg = 'Incorrect email or password.';
        } else {
          errorMsg = errorMsg.replaceAll(RegExp(r'\[.*?\]'), '').trim();
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMsg), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Branded Background Pattern
          Positioned(
            top: -80, right: -80,
            child: Container(
              width: 300, height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [AppColors.yellow.withValues(alpha: 0.08), Colors.transparent],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -50, left: -50,
            child: Icon(Icons.directions_car, size: 250, color: Colors.white.withValues(alpha: 0.02)),
          ),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 40),

                    // Brand Header
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                            color: AppColors.card,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.yellow.withValues(alpha: 0.3), width: 2),
                            boxShadow: [
                              BoxShadow(color: AppColors.yellow.withValues(alpha: 0.2), blurRadius: 30, spreadRadius: 5)
                            ]
                        ),
                        child: const Icon(Icons.support_agent, size: 48, color: AppColors.yellow),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Center(
                      child: Text(
                        'VehicleChacha',
                        style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: -1),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        _isLogin
                            ? 'Welcome back. The road misses you.'
                            : 'Join the family. Let Chacha guide your drive.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 14, height: 1.5, fontStyle: FontStyle.italic),
                      ),
                    ),
                    const SizedBox(height: 48),

                    // Form Section
                    AnimatedSize(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                      child: _isLogin
                          ? const SizedBox(width: double.infinity)
                          : Column(
                        children: [
                          _buildTextField(_nameCtrl, 'Full Name', Icons.person_outline, false),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                    _buildTextField(_emailCtrl, 'Email Address', Icons.email_outlined, false),
                    const SizedBox(height: 20),
                    _buildTextField(_passCtrl, 'Password', Icons.lock_outline, true),

                    const SizedBox(height: 40),

                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.yellow,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 8,
                          shadowColor: AppColors.yellow.withValues(alpha: 0.3),
                        ),
                        child: _loading
                            ? const CircularProgressIndicator(color: Colors.black)
                            : Text(
                            _isLogin ? 'Chacha, login karein' : 'Create My Account',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 0.5)
                        ),
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Toggle Mode
                    Center(
                      child: GestureDetector(
                        onTap: () => setState(() => _isLogin = !_isLogin),
                        child: RichText(
                          text: TextSpan(
                            text: _isLogin ? "New to the family? " : "Already part of the family? ",
                            style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
                            children: [
                              TextSpan(
                                text: _isLogin ? 'Join now' : 'Login here',
                                style: const TextStyle(color: AppColors.yellow, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, bool isPassword) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: isPassword,
          style: const TextStyle(color: Colors.white, fontSize: 15),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: AppColors.textMuted, size: 20),
            filled: true,
            fillColor: AppColors.card,
            contentPadding: const EdgeInsets.symmetric(vertical: 18),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.yellow, width: 2)),
          ),
          validator: (v) {
            if (v!.isEmpty) return 'This field is required';
            if (label.contains('Email') && !v.contains('@')) return 'Enter a valid email';
            if (isPassword && v.length < 6) return 'Min 6 characters';
            return null;
          },
        ),
      ],
    );
  }
}