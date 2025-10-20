// lib/screens/profile_tab.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../providers/theme_provider.dart';
import '../services/auth_service.dart';
import '../widgets/input_field.dart';
import 'login_page.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  final TextEditingController _nameController = TextEditingController();

  // --- Fungsi Update Nama Pengguna ---
  Future<void> _updateDisplayName(User user) async {
    _nameController.text = user.displayName ?? '';
    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ubah Nama Pengguna'),
        content: InputFieldWidget(
          controller: _nameController,
          label: 'Nama Baru',
          hint: 'Masukkan nama pengguna baru',
          keyboardType: TextInputType.text,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              if (_nameController.text.trim().isNotEmpty) {
                Navigator.pop(context, _nameController.text.trim());
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty && newName != user.displayName) {
      try {
        await user.updateDisplayName(newName);
        if (mounted) {
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Nama berhasil diperbarui!')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal memperbarui nama: ${e.toString()}')),
          );
        }
      }
    }
  }

  // --- FUNGSI BARU: Update Foto Profil ---
  Future<void> _updatePhotoURL(User user) async {
    final picker = ImagePicker();
    // 1. Pilih Gambar dari Galeri
    final XFile? pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
    );

    if (pickedFile == null) {
      return; // Dibatalkan
    }

    // Tampilkan loading indicator (jika ada)

    try {
      // 2. Upload ke Firebase Storage
      final file = File(pickedFile.path);
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('user_photos')
          .child('${user.uid}.jpg');

      final uploadTask = storageRef.putFile(file);
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      // 3. Perbarui photoURL di Firebase Auth
      await user.updatePhotoURL(downloadUrl);

      if (mounted) {
        setState(() {}); // Memperbarui UI untuk menampilkan foto baru
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Foto profil berhasil diperbarui!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengunggah foto: ${e.toString()}')),
        );
      }
    }
  }

  // --- Fungsi Logout ---
  void _handleLogout() async {
    await AuthService().signOut();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
        (Route<dynamic> route) => false,
      );
    }
  }

  // --- Fungsi Ganti Password ---
  void _handlePasswordReset(String email) async {
    final result = await AuthService().resetPassword(email);

    if (mounted) {
      if (result == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tautan ganti password telah dikirim ke email Anda.'),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengirim tautan: $result')),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final User? user = AuthService().currentUser;
    final Color actionColor = isDark
        ? Colors.lightBlueAccent
        : const Color(0xFF1976D2);

    if (user == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_person, size: 80, color: Color(0xFF1976D2)),
              const SizedBox(height: 20),
              const Text(
                'Anda saat ini dalam Mode Tamu.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                'Silakan Login atau Daftar untuk mengelola profil Anda.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: 200,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LoginPage(),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: actionColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  child: const Text(
                    'Login / Daftar',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final String displayName = user.displayName ?? 'Pengguna';
    final String email = user.email ?? 'Tidak terdaftar';
    // Gunakan key unik untuk memastikan NetworkImage di-refresh
    final String photoUrl = user.photoURL != null
        ? '${user.photoURL}?t=${DateTime.now().millisecondsSinceEpoch}'
        : '';

    return ListView(
      children: <Widget>[
        // --- Header Profil ---
        Container(
          padding: const EdgeInsets.only(top: 20, bottom: 20),
          color: const Color(0xFF1976D2),
          child: Column(
            children: [
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.white,
                    // Menggunakan NetworkImage dengan kondisi
                    backgroundImage: photoUrl.isNotEmpty
                        ? NetworkImage(photoUrl)
                        : null,
                    child: photoUrl.isEmpty
                        ? const Icon(
                            Icons.person,
                            size: 50,
                            color: Color(0xFF1976D2),
                          )
                        : null,
                  ),
                  InkWell(
                    onTap: () => _updatePhotoURL(
                      user,
                    ), // Panggil fungsi update foto yang sudah fungsional
                    child: const CircleAvatar(
                      radius: 15,
                      backgroundColor: Colors.black54,
                      child: Icon(
                        Icons.camera_alt,
                        size: 15,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                displayName,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                email,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
            ],
          ),
        ),

        // --- Kartu Pengaturan Akun ---
        Padding(
          padding: const EdgeInsets.only(top: 10.0),
          child: Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            elevation: 4,
            child: Column(
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 5,
                  ),
                  leading: Icon(Icons.edit, color: actionColor),
                  title: const Text('Ubah Nama Pengguna'),
                  subtitle: Text('Nama saat ini: $displayName'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _updateDisplayName(user),
                ),
                const Divider(height: 1, indent: 20, endIndent: 20),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 5,
                  ),
                  leading: Icon(Icons.lock, color: actionColor),
                  title: const Text('Ganti Password'),
                  subtitle: const Text('Tautan akan dikirim ke email Anda'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    _handlePasswordReset(user.email!);
                  },
                ),
              ],
            ),
          ),
        ),

        // --- Kartu Pengaturan Lain & Logout ---
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          elevation: 4,
          child: Column(
            children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 5,
                ),
                leading: Icon(
                  isDark ? Icons.light_mode : Icons.dark_mode,
                  color: actionColor,
                ),
                title: const Text('Mode Gelap'),
                trailing: Switch(
                  value: isDark,
                  // Menggunakan setThemeMode sesuai ThemeProvider Anda
                  onChanged: (value) => themeProvider.setThemeMode(
                    value ? ThemeMode.dark : ThemeMode.light,
                  ),
                  activeColor: actionColor,
                ),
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
                  // TODO: Tambahkan navigasi
                },
              ),
              const Divider(height: 1, indent: 20, endIndent: 20),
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
                onTap: _handleLogout,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
