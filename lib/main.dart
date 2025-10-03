// lib/main.dart

import 'package:flutter/material.dart';
import 'package:mobile/screens/login_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Modern Login Concept',
      theme: ThemeData(
        // Color concept: Deep Pink/Red
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFC2185B), 
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: const LoginPage(), // Set LoginPage sebagai halaman awal
    );
  }
}