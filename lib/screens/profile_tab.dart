// lib/screens/profile_tab.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Import User
import '../providers/theme_provider.dart';
import '../services/auth_service.dart'; // Import AuthService
import 'login_page.dart'; // Import LoginPage

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Ambil data user dari Firebase
    final User? user = AuthService().currentUser;
    final String displayName = user?.displayName ?? 'Pengguna';
    final String email = user?.email ?? 'Tidak terdaftar';

    return ListView(
      children: <Widget>[
        Container(
          padding: const EdgeInsets.only(top: 20, bottom: 20),
          color: const Color(0xFF1976D2),
          child: Column(
            children: [
              const CircleAvatar(
                radius: 50,
                backgroundColor: Colors.white,
                child: Icon(Icons.person, size: 50, color: Color(0xFF1976D2)),
              ),
              const SizedBox(height: 10),
              Text(
                displayName, // Tampilkan nama pengguna
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                email, // Tampilkan email pengguna
                style: const TextStyle(fontSize: 16, color: Colors.white70),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
          child: Card(
            elevation: 3,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              children: [
                // Theme Toggle
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 5,
                  ),
                  leading: Icon(
                    isDark ? Icons.dark_mode : Icons.light_mode,
                    color: const Color(0xFF1976D2),
                  ),
                  title: const Text('Dark Mode'),
                  trailing: Switch(
                    value: themeProvider.isDarkMode,
                    onChanged: (value) {
                      themeProvider.toggleTheme();
                    },
                    activeTrackColor: const Color(0xFF1976D2),
                  ),
                ),
                const Divider(height: 1, indent: 20, endIndent: 20),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 5,
                  ),
                  leading: const Icon(Icons.edit, color: Color(0xFF1976D2)),
                  title: const Text('Edit Profile'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    // Navigate to edit profile page
                  },
                ),
                const Divider(height: 1, indent: 20, endIndent: 20),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 5,
                  ),
                  leading: const Icon(Icons.settings, color: Color(0xFF1976D2)),
                  title: const Text('Settings'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    // Navigate to settings page
                  },
                ),
                const Divider(height: 1, indent: 20, endIndent: 20),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 5,
                  ),
                  leading: const Icon(
                    Icons.fitness_center,
                    color: Color(0xFF1976D2),
                  ),
                  title: const Text('Pull Up History'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    // Navigate to purchase history page
                  },
                ),
                const Divider(height: 1, indent: 20, endIndent: 20),
                // ListTile Logout
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 5,
                  ),
                  leading: const Icon(Icons.logout, color: Colors.red),
                  title: const Text(
                    'Logout',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () async {
                    await AuthService().signOut();
                    // Navigasi ke Login Page
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LoginPage(),
                      ),
                      (Route<dynamic> route) => false,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
