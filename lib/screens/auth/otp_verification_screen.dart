import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../services/auth_service.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String email;
  final String type; // 'login' or 'reset'

  const OtpVerificationScreen({
    super.key,
    required this.email,
    required this.type,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
    Future<void> _handleResendOtp() async {
      setState(() => _isLoading = true);
      try {
        if (widget.type == 'login') {
          // You may want to prompt for password, or store it securely after login attempt
          // For demo, show error if password is not available
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Resend OTP for login is not supported without password.')),
          );
        } else if (widget.type == 'reset') {
          await _authService.resendResetOtp(widget.email);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('OTP resent to your email.')),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString()), backgroundColor: Colors.redAccent),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  final _otpController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _authService = AuthService();
  bool _isLoading = false;
  bool _isOtpVerified = false; // Only used for 'reset' flow

  @override
  void dispose() {
    _otpController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleVerify() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      if (widget.type == 'login') {
        await _authService.verifyLoginOtp(widget.email, _otpController.text);
        if (mounted) {
          Navigator.pushNamedAndRemoveUntil(context, '/dashboard', (route) => false);
        }
      } else if (widget.type == 'reset') {
        // Step 1: Verify Reset OTP
        await _authService.verifyResetOtp(widget.email, _otpController.text);
        if (mounted) {
          Navigator.pushReplacementNamed(
            context,
            '/reset-password',
            arguments: {
              'email': widget.email,
              'otp': _otpController.text,
            },
          );
        }
      } else if (widget.type == 'profile_password') {
        if (!_isOtpVerified) {
          await _authService.verifyProfilePasswordOtp(_otpController.text);
          if (mounted) {
            setState(() {
              _isOtpVerified = true;
              _isLoading = false;
            });
          }
        } else {
          await _authService.updateProfilePassword(
            _otpController.text,
            _newPasswordController.text,
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Password changed successfully!")),
            );
            Navigator.pop(context);
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted && (widget.type == 'login' || _isOtpVerified)) {
         setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 40.0, vertical: 20.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isOtpVerified ? "New Password" : "Verification",
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                    letterSpacing: -1.0,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _isOtpVerified 
                    ? "Set a strong password for your account."
                    : "Enter the 6-digit code sent to ${widget.email}",
                  style: const TextStyle(
                    fontSize: 16,
                    color: AppTheme.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 56),

                if (!_isOtpVerified)
                  TextFormField(
                    controller: _otpController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      hintText: "Enter OTP",
                      prefixIcon: Icon(Icons.pin_outlined, size: 20),
                      counterText: "",
                    ),
                    validator: (value) {
                      if (value == null || value.length != 6) {
                        return "Enter 6-digit OTP";
                      }
                      return null;
                    },
                  ),

                if (!_isOtpVerified)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: _isLoading ? null : _handleResendOtp,
                        child: const Text('Resend OTP'),
                      ),
                    ],
                  ),

                if (_isOtpVerified)
                  TextFormField(
                    controller: _newPasswordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      hintText: "New Password",
                      prefixIcon: Icon(Icons.lock_outline_rounded, size: 20),
                    ),
                    validator: (value) {
                      if (value == null || value.length < 6) {
                        return "Password must be at least 6 characters";
                      }
                      return null;
                    },
                  ),

                const SizedBox(height: 48),
                
                ElevatedButton(
                  onPressed: _isLoading ? null : _handleVerify,
                  child: _isLoading 
                    ? const SizedBox(
                        height: 20, 
                        width: 20, 
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)
                      )
                    : Text(_isOtpVerified ? "Update Password" : "Verify Code"),
                ),
                
                if (!_isOtpVerified) ...[
                  const SizedBox(height: 24),
                  Center(
                    child: TextButton(
                      onPressed: () {
                        // Re-trigger OTP based on type
                        if (widget.type == 'login') {
                          // This would require passing password back or re-sending
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("Feature not implemented: Resend Login OTP")),
                          );
                        } else if (widget.type == 'reset') {
                          _authService.forgotPassword(widget.email);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("OTP resent!")),
                          );
                        } else if (widget.type == 'profile_password') {
                          _authService.requestPasswordChange();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("OTP resent!")),
                          );
                        }
                      },
                      child: const Text("Resend Code"),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
