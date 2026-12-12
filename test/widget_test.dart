import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:alattulis_app/main.dart';

void main() {
  testWidgets('ATK Mart menampilkan splash screen dan dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const AtkMartApp());

    // Memeriksa Splash Screen
    expect(find.text('ATK Mart'), findsOneWidget);

    expect(find.text('Semua Kebutuhan Tulis, Satu Tempat.'), findsOneWidget);

    // Menunggu timer 5 detik
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }

    // Menyelesaikan animasi perpindahan halaman
    await tester.pump(const Duration(milliseconds: 400));

    // Memeriksa dashboard
    expect(find.text('Katalog Produk'), findsOneWidget);

    // Memeriksa empat menu navigasi
    expect(find.byType(BottomNavigationBar), findsOneWidget);

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Kasir'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Toko'), findsOneWidget);
  });
}
