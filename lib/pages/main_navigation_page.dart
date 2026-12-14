import 'package:flutter/material.dart';

import 'dashboard_page.dart';
import 'transaksi_pos_page.dart';
import 'riwayat_transaksi_page.dart';
import 'profil_toko_page.dart';

// Halaman utama navigasi ATK Mart
class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key});

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  // Menyimpan indeks menu yang sedang aktif
  int _currentIndex = 0;

  // Daftar empat halaman utama aplikasi
  final List<Widget> _pages = [
    // 1. Beranda
    const DashboardPage(),

    // 2. Kasir POS
    const TransaksiPosPage(),

    // 3. Riwayat Transaksi
    const RiwayatTransaksiPage(),

    // 4. Profil Toko
    ProfilTokoPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Menampilkan halaman sesuai menu yang dipilih
      body: IndexedStack(index: _currentIndex, children: _pages),

      // Navigasi bawah empat menu
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(20),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,

          // Event ketika menu diklik
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },

          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,

          selectedItemColor: const Color(0xFF173B73),
          unselectedItemColor: Colors.grey,

          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 11,
          ),

          unselectedLabelStyle: const TextStyle(fontSize: 10),

          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.storefront_outlined),
              activeIcon: Icon(Icons.storefront),
              label: 'Beranda',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.shopping_cart_outlined),
              activeIcon: Icon(Icons.shopping_cart),
              label: 'Kasir',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long),
              label: 'Riwayat',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.store_outlined),
              activeIcon: Icon(Icons.store),
              label: 'Toko',
            ),
          ],
        ),
      ),
    );
  }
}
