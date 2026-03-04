import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../services/auth_service.dart';
import '../../utils/validators.dart';
import '../../config/routes.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _formKey   = GlobalKey<FormState>();
  bool  _isLoading = false;
  bool  _sent      = false;

  @override
  void dispose() { _emailCtrl.dispose(); super.dispose(); }

  Future<void> _handleReset() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await AuthService().forgotPassword(_emailCtrl.text.trim());
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) { ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.errorRed),
      ); }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(leading: const BackButton(), elevation: 0),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: _sent ? _buildSuccess(textTheme) : _buildForm(textTheme),
        ),
      ),
    );
  }

  Widget _buildForm(TextTheme t) => Form(
    key: _formKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Reset password', style: t.displaySmall),
        const SizedBox(height: 8),
        Text("Enter your email and we'll send a reset link.", style: t.bodyMedium),
        const SizedBox(height: 36),
        const Text('Email address', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
        const SizedBox(height: 8),
        TextFormField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _handleReset(),
          decoration: const InputDecoration(hintText: 'you@email.com'),
          validator: Validators.validateEmail,
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: _isLoading ? null : _handleReset,
          child: _isLoading
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Send reset link'),
        ),
      ],
    ),
  );

  Widget _buildSuccess(TextTheme t) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Container(
        width: 72, height: 72,
        decoration: BoxDecoration(color: AppTheme.accentGreen.withValues(alpha: 0.12), shape: BoxShape.circle),
        child: const Icon(Icons.mark_email_read_outlined, color: AppTheme.accentGreen, size: 36),
      ),
      const SizedBox(height: 24),
      Text('Check your inbox', style: t.headlineMedium),
      const SizedBox(height: 8),
      Text("We've sent a password reset link to ${_emailCtrl.text.trim()}",
          textAlign: TextAlign.center, style: t.bodyMedium),
      const SizedBox(height: 32),
      OutlinedButton(
        onPressed: () => Navigator.pushReplacementNamed(context, Routes.login),
        child: const Text('Back to sign in'),
      ),
    ],
  );
}
