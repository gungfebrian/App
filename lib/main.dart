// lib/main.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:t_move/screens/home_page.dart';
import 'package:t_move/screens/onboarding_page.dart';
import 'package:t_move/providers/theme_provider.dart';
import 'package:t_move/theme/app_theme.dart';
import 'package:t_move/services/auth_service.dart';
import 'firebase_options.dart';

/// Pastikan Anda sudah menjalankan:
/// flutter pub get
/// dan menambahkan dependency berikut di pubspec.yaml:
/// - firebase_core
/// - firebase_auth
/// - shared_preferences
/// - provider

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return MaterialApp(
          title: 'Pull-Up Counter',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeProvider.themeMode,
          home: const EntryWrapper(),
        );
      },
    );
  }
}

/// Wrapper utama untuk menentukan halaman awal:
/// - Onboarding (jika belum pernah dilihat)
/// - HomePage (jika sudah pernah melihat onboarding)
/// - Mengikuti status login Firebase Auth
class EntryWrapper extends StatefulWidget {
  const EntryWrapper({super.key});

  @override
  State<EntryWrapper> createState() => _EntryWrapperState();
}

class _EntryWrapperState extends State<EntryWrapper> {
  /// Mengecek apakah pengguna sudah pernah melihat halaman onboarding
  Future<bool> _checkOnboardingStatus() async {
    final prefs = await SharedPreferences.getInstance();
    // Nilai default = false (belum pernah onboarding)
    return prefs.getBool('hasViewedOnboarding') ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _checkOnboardingStatus(),
      builder: (context, snapshot) {
        // Saat masih memuat data SharedPreferences
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final hasViewedOnboarding = snapshot.data ?? false;

        // Jika belum pernah melihat onboarding
        if (!hasViewedOnboarding) {
          return const OnboardingPage();
        }

        // Jika sudah onboarding → cek status login Firebase Auth
        return StreamBuilder<User?>(
          stream: AuthService().userStream,
          builder: (context, authSnapshot) {
            if (authSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            // Jika pengguna sudah login → ke HomePage
            // Jika belum login → juga ke HomePage (mode tamu)
            return const HomePage();
          },
        );
      },
    );
  }
}
