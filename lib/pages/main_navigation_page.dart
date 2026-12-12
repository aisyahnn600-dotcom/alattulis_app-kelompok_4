
import 'package:flutter/material.dart';

import 'dashboard_page.dart';
import 'profil_toko_page.dart';

// Halaman utama navigasi ATK Mart
class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key});

  @override
  State<MainNavigationPage> createState() =>
      _MainNavigationPageState();
}

class _MainNavigationPageState
    extends State<MainNavigationPage> {
  // Menyimpan indeks menu yang sedang aktif
  int _currentIndex = 0;

  // Daftar empat halaman utama aplikasi
  final List<Widget> _pages = const [
    DashboardPage(),

    MenuPlaceholderPage(
      title: 'Kasir',
      icon: Icons.point_of_sale,
      description: 'Halaman transaksi penjualan ATK Mart.',
      note:
          'Fitur kasir dan pembayaran akan dikembangkan '
          'pada Minggu 14.',
    ),

    MenuPlaceholderPage(
      title: 'Riwayat',
      icon: Icons.receipt_long,
      description: 'Halaman riwayat transaksi dan laporan toko.',
      note:
          'Fitur riwayat dan laporan akan dikembangkan '
          'pada tahap berikutnya.',
    ),

    // Tab Toko: Profil Toko dan Kelola Karyawan P12
    ProfilTokoPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Menampilkan halaman sesuai menu yang dipilih
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),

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
          unselectedItemColor: Colors.grey.shade500,

          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 11,
          ),

          unselectedLabelStyle:
              const TextStyle(fontSize: 10),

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

// Widget halaman sementara untuk menu yang belum dikembangkan
class MenuPlaceholderPage extends StatelessWidget {
  final String title;
  final IconData icon;
  final String description;
  final String note;

  const MenuPlaceholderPage({
    super.key,
    required this.title,
    required this.icon,
    required this.description,
    required this.note,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),

      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6EDF8),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  icon,
                  size: 65,
                  color: const Color(0xFF173B73),
                ),
              ),

              const SizedBox(height: 20),

              Text(
                title,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF173B73),
                ),
              ),

              const SizedBox(height: 10),

              Text(
                description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  color: Colors.black87,
                ),
              ),

              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.amber.shade200,
                  ),
                ),
                child: Text(
                  note,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
