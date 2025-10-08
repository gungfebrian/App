import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Import SharedPreferences

import 'package:mobile/screens/home_page.dart';
import 'package:mobile/screens/onboarding_page.dart'; // Import Onboarding
import 'package:mobile/providers/theme_provider.dart';
import 'package:mobile/theme/app_theme.dart';
import 'package:mobile/services/auth_service.dart'; // Import Auth Service
import 'firebase_options.dart';

void main() async {
  // WAJIB: Memastikan inisialisasi binding Flutter sebelum memanggil Firebase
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
      builder: (context, themeProvider, child) {
        return MaterialApp(
          title: 'Pull-Up Counter',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeProvider.themeMode,
          // Menggunakan EntryWrapper sebagai halaman awal
          home: const EntryWrapper(),
        );
      },
    );
  }
}

// Wrapper baru untuk memeriksa status onboarding dan autentikasi
class EntryWrapper extends StatelessWidget {
  const EntryWrapper({super.key});

  // Fungsi untuk memeriksa apakah Onboarding sudah dilihat
  Future<bool> _checkOnboardingStatus() async {
    final prefs = await SharedPreferences.getInstance();
    // Jika 'onboarding_completed' belum ada, kembalikan false (perlu ditampilkan)
    return prefs.getBool('onboarding_completed') ?? false;
  }

  @override
  Widget build(BuildContext context) {
    // Memeriksa status Onboarding terlebih dahulu
    return FutureBuilder<bool>(
      future: _checkOnboardingStatus(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          // Tampilkan loading saat menunggu SharedPreferences
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final bool onboardingCompleted = snapshot.data ?? false;

        if (!onboardingCompleted) {
          // Tampilkan Onboarding jika belum selesai. (CONST DIHAPUS)
          return OnboardingPage();
        }

        // Jika Onboarding sudah selesai, cek status login Firebase
        return StreamBuilder(
          stream: AuthService().userStream,
          builder: (context, authSnapshot) {
            if (authSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            // Jika user login, atau user belum login (mode tamu), tetap ke HomePage
            // (CONST DIHAPUS untuk konsistensi meskipun HomePage mungkin const)
            return HomePage();
          },
        );
      },
    );
  }
}
