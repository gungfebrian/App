import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'camera_screen.dart';
import '../services/auth_service.dart'; // Import AuthService
import 'login_page.dart'; // Import LoginPage

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  // Catatan: Nilai ini harus diambil dari Firestore jika pengguna login
  final int _currentPullUps = 15;
  int _goalPullUps = 25;

  Future<void> _showGoalsDialog(BuildContext context) async {
    // --- PENGECEKAN AUTENTIKASI ---
    if (AuthService().currentUser == null) {
      // Jika pengguna tamu mencoba mengatur goal, tampilkan dialog login
      await _showLoginRequiredDialog(
        context,
        'Untuk mengatur dan menyimpan target Anda',
      );
      return;
    }
    // --- AKHIR PENGECEKAN ---

    int tempGoal = _goalPullUps;

    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Set Your Goal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('How many pull-ups would you like to achieve?'),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove),
                    onPressed: () {
                      if (tempGoal > 5) {
                        // Minimum goal of 5
                        setState(() => tempGoal--);
                      }
                    },
                  ),
                  SizedBox(
                    width: 50,
                    child: Text(
                      '$tempGoal',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 20),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: () {
                      setState(() => tempGoal++);
                    },
                  ),
                ],
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('Save'),
              onPressed: () {
                setState(() {
                  _goalPullUps = tempGoal;
                });
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _showInstructionsDialog(BuildContext context) async {
    // Pengecekan Autentikasi sebelum menunjukkan instruksi
    if (AuthService().currentUser == null) {
      await _showLoginRequiredDialog(
        context,
        'Untuk memulai sesi latihan dan menyimpan hasilnya',
      );
      return;
    }

    return showDialog<void>(
      context: context,
      barrierDismissible: false, // user must tap button!
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Camera Usage Guide'),
          content: const SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                Text(
                  'Please follow these steps for accurate pull-up detection:',
                ),
                SizedBox(height: 15),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("1. "),
                    Expanded(
                      child: Text(
                        "Place your phone 2-3 meters in front of you.",
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("2. "),
                    Expanded(
                      child: Text(
                        "Ensure your full body is visible in the frame.",
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("3. "),
                    Expanded(
                      child: Text("Face the camera while doing pull-ups."),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("4. "),
                    Expanded(
                      child: Text("Make sure the lighting is good enough."),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
            TextButton(
              child: const Text('Continue'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _proceedToCamera(context);
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _proceedToCamera(BuildContext context) async {
    // Jika authService().currentUser == null, pengecekan di _showInstructionsDialog sudah menangkapnya

    // Permintaan izin kamera (Logika yang sudah ada)
    final status = await Permission.camera.request();
    if (status.isGranted) {
      // Logika mendapatkan kamera dan navigasi yang sudah ada
      final cameras = await availableCameras();
      if (cameras.isNotEmpty) {
        final frontCamera = cameras.firstWhere(
          (camera) => camera.lensDirection == CameraLensDirection.front,
          orElse: () => cameras.first,
        );
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CameraScreen(camera: frontCamera),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No camera found on this device.')),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Camera permission is required to start a session.'),
        ),
      );
    }
  }

  // Dialog baru: Jelaskan mengapa login diperlukan
  Future<void> _showLoginRequiredDialog(
    BuildContext context,
    String actionPurpose,
  ) async {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Login Diperlukan'),
          content: Text('$actionPurpose, Anda harus mendaftar atau masuk.'),
          actions: <Widget>[
            TextButton(
              child: const Text('Batal'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            ElevatedButton(
              child: const Text('LOGIN / REGISTER'),
              onPressed: () {
                Navigator.of(context).pop();
                // Navigasi ke halaman Login
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginPage()),
                );
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Hitungan Goals: menggunakan data mock jika belum login
    final double progress = _goalPullUps > 0
        ? _currentPullUps / _goalPullUps
        : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Goals Card
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Your Goals",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () => _showGoalsDialog(
                          context,
                        ), // Dilindungi oleh cek login
                        color: const Color(0xFF1976D2),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.grey,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFF1976D2),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "$_currentPullUps/$_goalPullUps Pull-ups",
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        "${(progress * 100).toInt()}% Completed",
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 30),

          // Motivational Card
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            color: const Color(0xFF1976D2),
            child: const Padding(
              padding: EdgeInsets.all(20.0),
              child: Column(
                children: [
                  Text(
                    "Ready for a new challenge?",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    "Let's beat your personal best today!",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 40),

          // Start Workout Button
          ElevatedButton.icon(
            icon: const Icon(Icons.play_arrow, size: 30),
            label: const Text('START'),
            onPressed: () =>
                _showInstructionsDialog(context), // Trigger cek login di dalam
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1976D2), // Blue color
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 20),
              textStyle: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
              elevation: 5,
            ),
          ),
          const SizedBox(height: 40),

          // Last Session Summary
          const Text(
            "Last Session (Guest Mode)", // Ubah label untuk mode tamu
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            child: const ListTile(
              contentPadding: EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 10,
              ),
              leading: CircleAvatar(
                backgroundColor: Color(0xFF1976D2),
                foregroundColor: Colors.white,
                child: Icon(Icons.fitness_center),
              ),
              title: Text(
                '15 Pull Ups',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('October 3, 2025 - 2 min 30 sec'),
              trailing: Icon(Icons.chevron_right),
            ),
          ),
        ],
      ),
    );
  }
}
