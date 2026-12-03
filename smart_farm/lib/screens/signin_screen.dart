import 'package:flutter/material.dart';
import 'package:smart_farm/screens/login_screen.dart';

/// Legacy sign-in screen redirected to OTP Login.
/// Password entry has been completely removed; authentication is exclusively OTP-based.
class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const LoginScreen();
  }
}
