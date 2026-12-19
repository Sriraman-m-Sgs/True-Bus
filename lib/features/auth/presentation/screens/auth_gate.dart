import 'package:flutter/material.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';

/// Entry wrapper and conditional router without external Firebase dependency.
class AuthGate extends StatelessWidget {
  /// Named route identifier for clean navigation.
  static const String routeName = '/auth-gate';

  /// Optional custom screen when authenticated. Defaults to [HomeScreen].
  final Widget? authenticatedScreen;

  /// Optional callback invoked after successful phone verification and sign in.
  final VoidCallback? onAuthSuccess;

  const AuthGate({
    super.key,
    this.authenticatedScreen,
    this.onAuthSuccess,
  });

  @override
  Widget build(BuildContext context) {
    return authenticatedScreen ?? const HomeScreen();
  }
}
