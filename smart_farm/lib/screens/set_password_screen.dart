import 'package:flutter/material.dart';
import 'package:smart_farm/screens/language_selection_screen.dart';

/// Legacy SetPasswordScreen redirected directly to LanguageSelectionScreen / MainScreen.
/// Password entry has been removed from Krushi Mithra in favor of 100% OTP login.
class SetPasswordScreen extends StatefulWidget {
  final String? email;
  final String? phone;
  const SetPasswordScreen({super.key, this.email, this.phone});

  @override
  State<SetPasswordScreen> createState() => _SetPasswordScreenState();
}

class _SetPasswordScreenState extends State<SetPasswordScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LanguageSelectionScreen()),
        (route) => false,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}
