import 'package:flutter/material.dart';

void main() {
  // Pastikan untuk menambahkan font 'Inter' ke pubspec.yaml jika ingin menggunakannya.
  // Jika tidak, Flutter akan menggunakan font default yang tersedia.
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stylish Login',
      // 1. Setup Tema Modern dan Cerah
      theme: ThemeData(
        // Menggunakan warna seed yang cerah
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4A148C), // Deep Purple Accent
          brightness: Brightness.light,
          primary: const Color(0xFF4A148C), 
        ),
        useMaterial3: true,
        // Kustomisasi global untuk Input Fields
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white.withOpacity(0.95), // Isi putih agak transparan
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide.none, // Hapus garis tepi
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            // Highlight tebal saat fokus
            borderSide: const BorderSide(color: Color(0xFF8E2DE2), width: 2.5), 
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 20.0),
          labelStyle: TextStyle(color: Colors.grey[700]),
        ),
        // Kustomisasi global untuk Elevated Button
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF8E2DE2), // Warna tombol ungu yang kuat
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            textStyle: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            elevation: 8, // Tambahkan bayangan yang kuat
          ),
        ),
      ),
      home: const StylishLoginPage(),
    );
  }
}

class StylishLoginPage extends StatefulWidget {
  const StylishLoginPage({super.key});

  @override
  State<StylishLoginPage> createState() => _StylishLoginPageState();
}

class _StylishLoginPageState extends State<StylishLoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;

  void _login() {
    // Validasi dasar
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Harap masukkan email dan kata sandi.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    // Simulasi penundaan login
    Future.delayed(const Duration(seconds: 3), () {
      setState(() {
        _isLoading = false;
      });

      // Contoh Logika Dummy (ganti dengan logika Auth Anda)
      if (_emailController.text == 'test@app.com' && _passwordController.text == 'password') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Selamat datang, ${_emailController.text}! Login Berhasil!'),
            backgroundColor: Theme.of(context).colorScheme.secondary,
          ),
        );
      } else {
         ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Kredensial tidak valid. Coba test@app.com / password'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Gradient Keren: Violet ke Dark Indigo
    const List<Color> gradientColors = [
      Color(0xFF8E2DE2), // Deep Violet
      Color(0xFF4A00E0), // Darker Indigo
    ];

    return Scaffold(
      // Hapus AppBar untuk desain full-screen yang imersif
      body: Stack(
        children: [
          // Background Gradient yang Keren
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: gradientColors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32.0),
              child: SizedBox(
                width: MediaQuery.of(context).size.width * 0.9, // Lebar Responsif
                // Card Login yang Elegan
                child: Card(
                  elevation: 15,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25), // Sudut lebih melengkung
                  ),
                  color: Colors.white.withOpacity(0.98), // Kartu putih hampir solid
                  child: Padding(
                    padding: const EdgeInsets.all(36.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Header Dekoratif yang mencolok
                        Text(
                          'Selamat Datang Kembali!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            color: gradientColors[1], // Warna sesuai gradient
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Masuk untuk melanjutkan ke dashboard Anda.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 40),

                        // Input Email
                        TextField(
                          controller: _emailController,
                          decoration: const InputDecoration(
                            labelText: 'Alamat Email',
                            prefixIcon: Icon(Icons.email_outlined, color: Color(0xFF8E2DE2)),
                          ),
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 20),

                        // Input Password
                        TextField(
                          controller: _passwordController,
                          decoration: const InputDecoration(
                            labelText: 'Kata Sandi',
                            prefixIcon: Icon(Icons.lock_outline, color: Color(0xFF8E2DE2)),
                          ),
                          obscureText: true,
                        ),
                        const SizedBox(height: 40),

                        // Tombol Login dengan Indikator Loading
                        ElevatedButton(
                          onPressed: _isLoading ? null : _login,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isLoading ? Colors.grey[400] : gradientColors[0], // Warna tombol saat loading
                            elevation: _isLoading ? 0 : 8,
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 3,
                                    color: Colors.white, 
                                  ),
                                )
                              : const Text('MASUK'),
                        ),

                        const SizedBox(height: 20),
                        // Footer Link
                        TextButton(
                          onPressed: () {
                             ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Halaman Lupa Kata Sandi (Tambahkan Navigasi)')),
                            );
                          },
                          child: Text(
                            'Lupa Kata Sandi?',
                            style: TextStyle(color: gradientColors[0], fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
