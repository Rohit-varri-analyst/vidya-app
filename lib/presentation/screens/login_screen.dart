import 'package:flutter/material.dart';
import '../../core/constants/constants.dart';
import 'dashboard_screen.dart';

/// LoginScreen presents a premium OTP/Phone verification interface optimized
/// for low-cost student mobile devices.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _isOtpStage = false;
  bool _isLoading = false;
  String _errorMessage = '';

  Future<void> _requestOtp() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    // Simulate OTP verification API roundtrip
    await Future.delayed(const Duration(milliseconds: 1200));

    setState(() {
      _isLoading = false;
      _isOtpStage = true;
    });
  }

  Future<void> _verifyOtpAndLogin() async {
    if (_otpController.text.length != 6) {
      setState(() {
        _errorMessage = 'Please enter a valid 6-digit OTP code.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    // Simulate validation and profile login
    await Future.delayed(const Duration(milliseconds: 1000));

    setState(() {
      _isLoading = false;
    });

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const DashboardScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 40.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 40),
                // App Logo Typography
                Text(
                  'V I D Y A',
                  style: TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                    foreground: Paint()
                      ..shader = const LinearGradient(
                        colors: [VidyaColors.primary, VidyaColors.accent],
                      ).createShader(const Rect.fromLTWH(0.0, 0.0, 300.0, 80.0)),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your Offline-First AI Tutor',
                  style: TextStyle(
                    fontSize: 16,
                    color: VidyaColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 60),

                Text(
                  _isOtpStage ? 'Verify Identity' : 'Welcome to Vidya',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: VidyaColors.textLight,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _isOtpStage
                      ? 'Enter the 6-digit verification code sent to your phone.'
                      : 'Log in with your phone number to access offline lessons.',
                  style: const TextStyle(
                    fontSize: 14,
                    color: VidyaColors.textMuted,
                  ),
                ),
                const SizedBox(height: 32),

                if (_errorMessage.isNotEmpty) ...[
                  Text(
                    _errorMessage,
                    style: const TextStyle(color: VidyaColors.error, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                ],

                // Input Forms
                if (!_isOtpStage) ...[
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(color: VidyaColors.textLight),
                    decoration: InputDecoration(
                      labelText: 'Phone Number',
                      labelStyle: const TextStyle(color: VidyaColors.textMuted),
                      prefixText: '+91 ',
                      prefixStyle: const TextStyle(color: VidyaColors.textLight, fontWeight: FontWeight.bold),
                      filled: true,
                      fillColor: VidyaColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: VidyaColors.primary, width: 1.5),
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.length != 10) {
                        return 'Enter a valid 10-digit phone number.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _requestOtp,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: VidyaColors.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Text(
                              'Send OTP Verification',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                    ),
                  ),
                ] else ...[
                  TextFormField(
                    controller: _otpController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: VidyaColors.textLight),
                    maxLength: 6,
                    decoration: InputDecoration(
                      labelText: '6-Digit OTP Code',
                      labelStyle: const TextStyle(color: VidyaColors.textMuted),
                      filled: true,
                      fillColor: VidyaColors.surface,
                      counterStyle: const TextStyle(color: VidyaColors.textMuted),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: VidyaColors.accent, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _verifyOtpAndLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: VidyaColors.accent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Text(
                              'Verify & Proceed',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: TextButton(
                      onPressed: () {
                        setState(() {
                          _isOtpStage = false;
                          _otpController.clear();
                        });
                      },
                      child: const Text(
                        'Change Phone Number',
                        style: TextStyle(color: VidyaColors.textMuted),
                      ),
                    ),
                  )
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
