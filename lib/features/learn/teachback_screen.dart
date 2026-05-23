// Re-export shim so app.dart's existing import works unchanged.
// The real implementation lives in the teachback feature module.
export '../teachback/screens/teachback_main_screen.dart'
    show TeachBackMainScreen;

/// TeachBackScreen — alias kept for backward compat with app.dart routes.
///
/// The full feature is in:
///   lib/features/teachback/
///     ├── models/
///     ├── services/
///     ├── providers/
///     ├── widgets/
///     └── screens/teachback_main_screen.dart
import 'package:flutter/material.dart';
import '../teachback/screens/teachback_main_screen.dart';

class TeachBackScreen extends StatelessWidget {
  const TeachBackScreen({super.key});

  @override
  Widget build(BuildContext context) => const TeachBackMainScreen();
}
