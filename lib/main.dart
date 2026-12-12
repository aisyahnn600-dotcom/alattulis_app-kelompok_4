import 'package:flutter/material.dart';

import 'pages/splash_screen_page.dart';

void main() {
  runApp(const AtkMartApp());
}

class AtkMartApp extends StatelessWidget {
  const AtkMartApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ATK Mart',
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        useMaterial3: true,

        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF173B73),
          brightness: Brightness.light,
        ),

        scaffoldBackgroundColor: const Color(0xFFF5F7FB),

        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF173B73),
          foregroundColor: Colors.white,
          centerTitle: false,
          elevation: 0,
        ),

        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Colors.white,
          selectedItemColor: Color(0xFF173B73),
          unselectedItemColor: Colors.grey,
        ),
      ),

      // Halaman pertama saat aplikasi dibuka
      home: const SplashScreenPage(),
    );
  }
}
