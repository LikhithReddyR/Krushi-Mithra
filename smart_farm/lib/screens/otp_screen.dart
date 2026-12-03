import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smart_farm/screens/language_selection_screen.dart';
import 'package:smart_farm/services/auth_service.dart';
import 'package:smart_farm/widgets/farm_loader.dart';

class OtpScreen extends StatefulWidget {
  final String email;
  final String generatedOtp;

  const OtpScreen({
    super.key,
    required this.email,
    required this.generatedOtp,
  });

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _otpController = TextEditingController();
  bool _isVerifying = false;
  String? _errorMessage;
  late String _currentGeneratedOtp;

  @override
  void initState() {
    super.initState();
    _currentGeneratedOtp = widget.generatedOtp;
  }

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  void _verifyOtp() async {
    final enteredOtp = _otpController.text.trim();
    if (enteredOtp.length != 4) {
      setState(() => _errorMessage = 'Please enter a 4-digit verification code');
      return;
    }

    if (enteredOtp != _currentGeneratedOtp) {
      setState(() => _errorMessage = 'Invalid OTP. Please check the code in your email and try again.');
      return;
    }

    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    try {
      final emailClean = widget.email.trim();
      var userQuery = await FirebaseFirestore.instance
          .collection('users')
          .where('email', isEqualTo: emailClean)
          .get();

      if (userQuery.docs.isEmpty && emailClean != emailClean.toLowerCase()) {
        userQuery = await FirebaseFirestore.instance
            .collection('users')
            .where('email', isEqualTo: emailClean.toLowerCase())
            .get();
      }

      if (!mounted) return;

      AuthService.clearMemoryCache();

      if (userQuery.docs.isNotEmpty) {
        final userDoc = userQuery.docs.first;
        final userData = userDoc.data();
        final uid = userDoc.id;
        final name = (userData['name'] as String?)?.trim();

        // 1. Save local persistent session across app restarts and APK sharing
        await AuthService.saveSession(
          email: emailClean,
          uid: uid,
          name: name,
        );
        if (name != null && name.isNotEmpty) {
          await AuthService.updateUserName(name);
        }

        // 2. Ensure Firebase Auth has an active session for Firestore rules
        await AuthService.ensureFirebaseAuthUser(email: emailClean);

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.verified_user, color: Colors.white),
                const SizedBox(width: 12),
                const Text('Email verified! Welcome back!', style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            backgroundColor: Theme.of(context).primaryColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
          ),
        );
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LanguageSelectionScreen()),
          (route) => false,
        );
      } else {
        // New User: Automatically create user profile and log in via OTP (No password required)
        final rawPrefix = emailClean.split('@').first;
        final cleanLetters = rawPrefix.replaceAll(RegExp(r'[^a-zA-Z]'), ' ').trim();
        final displayName = cleanLetters.isNotEmpty
            ? cleanLetters.split(RegExp(r'\s+')).map((s) => s.isNotEmpty ? s[0].toUpperCase() + s.substring(1) : '').join(' ').trim()
            : 'Farmer';

        final newUserRef = FirebaseFirestore.instance.collection('users').doc();
        final uid = newUserRef.id;

        await newUserRef.set({
          'name': displayName,
          'email': emailClean,
          'fatherName': '',
          'phone': '',
          'location': 'Karnataka, India',
          'majorCrops': '',
          'farmSize': '2.5 Acres',
          'profileUrl': '',
          'profileImageUrl': '',
          'createdAt': FieldValue.serverTimestamp(),
          'authMethod': 'otp',
        }, SetOptions(merge: true));

        await AuthService.saveSession(
          email: emailClean,
          uid: uid,
          name: displayName,
        );
        await AuthService.updateUserName(displayName);
        await AuthService.ensureFirebaseAuthUser(email: emailClean);

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.verified_user, color: Colors.white),
                const SizedBox(width: 12),
                const Text('OTP Verified! Welcome to Krushi Mithra!', style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            backgroundColor: Theme.of(context).primaryColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
          ),
        );

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LanguageSelectionScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
        _errorMessage = 'Verification check failed: ${e.toString()}';
      });
    }
  }

  void _resendCode() async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Resending verification email...'),
        backgroundColor: Theme.of(context).primaryColor,
        behavior: SnackBarBehavior.floating,
      ),
    );

    final url = Uri.parse('https://api.emailjs.com/api/v1.0/email/send');
    final payload = {
      'service_id': 'service_g4d3w1k',
      'template_id': 'template_r0maln8',
      'user_id': 'wMXjrpZbN63JPeO6Z',
      'template_params': {
        'to_email': widget.email,
        'email': widget.email,
        'user_email': widget.email,
        'recipient': widget.email,
        'to': widget.email,
        'from_name': 'Krushi Mithra Support',
        'subject': 'Your Krushi Mithra OTP Verification Code: $_currentGeneratedOtp',
        'app_name': 'Krushi Mithra',
        'otp_code': _currentGeneratedOtp,
        'message': 'Your Krushi Mithra verification code is $_currentGeneratedOtp. Valid for 10 minutes. Please do not share this OTP with anyone.',
        'year': DateTime.now().year.toString(),
        'time': DateTime.now().toLocal().toString().substring(0, 19),
      },
    };

    try {
      final response = await http.post(
        url,
        headers: {
          'origin': 'http://localhost',
          'Content-Type': 'application/json',
        },
        body: json.encode(payload),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('A new OTP email has been sent to ${widget.email}! Check your Inbox or Spam folder.'),
            backgroundColor: Theme.of(context).primaryColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to resend email: ${response.body}'), backgroundColor: Colors.red.shade800),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error resending email: $e'), backgroundColor: Colors.red.shade800),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Theme.of(context).iconTheme.color),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.mark_email_read_rounded, size: 64, color: Theme.of(context).primaryColor),
              const SizedBox(height: 16),
              const Text(
                'Verify Email',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'We have sent a 4-digit code to\n${widget.email}',
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7), height: 1.4),
              ),
              const SizedBox(height: 40),
              TextField(
                controller: _otpController,
                keyboardType: TextInputType.number,
                maxLength: 4,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 32, letterSpacing: 16, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: '0000',
                  errorText: _errorMessage,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 2),
                  ),
                ),
                onChanged: (val) {
                  if (val.length == 4) _verifyOtp();
                  if (_errorMessage != null) setState(() => _errorMessage = null);
                },
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isVerifying ? null : _verifyOtp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: _isVerifying
                      ? const SizedBox(width: 22, height: 22, child: FarmLoader.small())
                      : const Text('Verify & Login', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
              const SizedBox(height: 24),
              TextButton(
                onPressed: _resendCode,
                child: Text('Resend Code', style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Theme.of(context).primaryColor.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.mark_email_unread_outlined, size: 18, color: Theme.of(context).primaryColor),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "Didn't receive the email? Please check your Spam/Junk folder and tap 'Report Not Spam'.",
                        style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.bodySmall?.color, height: 1.3),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


