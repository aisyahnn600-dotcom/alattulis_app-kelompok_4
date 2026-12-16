import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/transaksi.dart';

class ThermalReceiptHelper {
  static final NumberFormat _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  // 1. RENDERER GAMBAR PRODUK
  static Widget buildProductImage(
    String? gambarUrl, {
    double? height,
    double? width,
    BoxFit fit = BoxFit.cover,
  }) {
    final fallbackBox = Container(
      height: height,
      width: width,
      color: Colors.grey.shade200,
      alignment: Alignment.center,
      child: const Icon(
        Icons.inventory_2_outlined,
        size: 36,
        color: Colors.grey,
      ),
    );

    if (gambarUrl == null || gambarUrl.trim().isEmpty) {
      return fallbackBox;
    }

    if (gambarUrl.startsWith('data:image')) {
      try {
        final commaIdx = gambarUrl.indexOf(',');
        final payload = gambarUrl.substring(commaIdx + 1);
        final bytes = base64Decode(payload);

        return Image.memory(
          bytes,
          height: height,
          width: width,
          fit: fit,
          errorBuilder: (context, error, stackTrace) => fallbackBox,
        );
      } catch (_) {
        return fallbackBox;
      }
    }

    if (gambarUrl.startsWith('assets/')) {
      return Image.asset(
        gambarUrl,
        height: height,
        width: width,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => fallbackBox,
      );
    }

    return Image.network(
      gambarUrl,
      height: height,
      width: width,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => fallbackBox,
    );
  }

  // 2. FORMAT STRUK THERMAL 32 KARAKTER
  static String _center32(String text) {
    if (text.length >= 32) return text;
    final padding = (32 - text.length) ~/ 2;
    return '${' ' * padding}$text';
  }

  static String _leftRight32(String left, String right) {
    final spaces = 32 - left.length - right.length;

    if (spaces <= 0) {
      return '$left\n${right.padLeft(32)}';
    }

    return '$left${' ' * spaces}$right';
  }

  // 3. GENERATOR STRUK THERMAL 58MM
  static Future<String> generateThermalText58mm({
    required Transaksi transaksi,
    required List<DetailTransaksi> details,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    final namaToko = prefs.getString('nama_toko') ?? 'ATK Mart';
    final alamatToko = prefs.getString('alamat_toko') ?? '';
    final teleponToko = prefs.getString('telepon_toko') ?? '';

    final buffer = StringBuffer();
    final garis = '-' * 32;

    buffer.writeln(_center32(namaToko.toUpperCase()));

    if (alamatToko.isNotEmpty) {
      buffer.writeln(_center32(alamatToko));
    }

    if (teleponToko.isNotEmpty) {
      buffer.writeln(_center32(teleponToko));
    }

    buffer.writeln(garis);
    buffer.writeln('No: ${transaksi.nomorFaktur}');
    buffer.writeln('Tgl: ${transaksi.tanggalTransaksi}');
    buffer.writeln(
      'Kasir: ${transaksi.namaKaryawan ?? '-'}',
    );
    buffer.writeln(
      'Pelanggan: ${transaksi.namaPelanggan ?? 'Umum'}',
    );
    buffer.writeln(garis);

    for (final item in details) {
      buffer.writeln(item.namaProduk);

      buffer.writeln(
        _leftRight32(
          '${item.jumlahQty} x ${_currency.format(item.hargaSatuan)}',
          _currency.format(item.subtotal),
        ),
      );
    }

    buffer.writeln(garis);

    buffer.writeln(
      _leftRight32(
        'Total Item',
        transaksi.totalItem.toString(),
      ),
    );

    buffer.writeln(
      _leftRight32(
        'TOTAL',
        _currency.format(transaksi.totalBelanja),
      ),
    );

    buffer.writeln(
      _leftRight32(
        'Bayar',
        _currency.format(transaksi.nominalBayar),
      ),
    );

    buffer.writeln(
      _leftRight32(
        'Kembali',
        _currency.format(transaksi.nominalKembali),
      ),
    );

    buffer.writeln(
      'Metode: ${transaksi.metodePembayaran}',
    );

    buffer.writeln(
      'Status: ${transaksi.statusTransaksi}',
    );

    buffer.writeln(garis);
    buffer.writeln(_center32('TERIMA KASIH'));
    buffer.writeln(_center32('Selamat Berbelanja Kembali'));
    buffer.writeln(_center32('ATK Mart'));

    return buffer.toString();
  }

  // 4. GENERATOR LAPORAN CSV
  static String _escapeCsv(Object? value) {
    final text = (value ?? '').toString();
    return '"${text.replaceAll('"', '""')}"';
  }

  static String generateCsvReport(
    List<Transaksi> transaksiList,
  ) {
    final buffer = StringBuffer();

    buffer.writeln(
      'Nomor Faktur,Tanggal,Kasir,Pelanggan,'
      'Total Item,Total Belanja,Nominal Bayar,'
      'Kembalian,Metode Pembayaran,Status',
    );

    for (final transaksi in transaksiList) {
      final row = [
        transaksi.nomorFaktur,
        transaksi.tanggalTransaksi,
        transaksi.namaKaryawan ?? '-',
        transaksi.namaPelanggan ?? 'Umum',
        transaksi.totalItem,
        transaksi.totalBelanja,
        transaksi.nominalBayar,
        transaksi.nominalKembali,
        transaksi.metodePembayaran,
        transaksi.statusTransaksi,
      ];

      buffer.writeln(
        row.map(_escapeCsv).join(','),
      );
    }

    return buffer.toString();
  }

  // 5. PREVIEW STRUK THERMAL
  static Future<void> showThermalPreviewDialog(
    BuildContext context, {
    required Transaksi transaksi,
    required List<DetailTransaksi> details,
  }) async {
    final receipt = await generateThermalText58mm(
      transaksi: transaksi,
      details: details,
    );

    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Struk Thermal 58mm'),
          content: SingleChildScrollView(
            child: Container(
              padding: const EdgeInsets.all(12),
              color: Colors.white,
              child: SelectableText(
                receipt,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  color: Colors.black,
                ),
              ),
            ),
          ),
          actions: [
            TextButton.icon(
              icon: const Icon(Icons.copy),
              label: const Text('Salin'),
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(text: receipt),
                );

                if (!ctx.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Struk berhasil disalin'),
                  ),
                );
              },
            ),
            TextButton.icon(
              icon: const Icon(Icons.share),
              label: const Text('WhatsApp'),
              onPressed: () async {
                final uri = Uri.https(
                  'wa.me',
                  '/',
                  {'text': '```\n$receipt\n```'},
                );

                bool success = false;

                try {
                  success = await launchUrl(
                    uri,
                    mode: LaunchMode.externalApplication,
                  );
                } catch (_) {
                  success = false;
                }

                if (!ctx.mounted) return;

                if (!success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'WhatsApp tidak dapat dibuka',
                      ),
                    ),
                  );
                }
              },
            ),
            TextButton.icon(
              icon: const Icon(Icons.print),
              label: const Text('Cetak 58mm'),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Simulasi cetak struk Thermal 58mm',
                    ),
                  ),
                );
              },
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  // 6. PREVIEW DAN SALIN LAPORAN CSV
  static Future<void> showCsvPreviewDialog(
    BuildContext context,
    List<Transaksi> transaksiList,
  ) async {
    final csv = generateCsvReport(transaksiList);

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Ekspor Laporan CSV'),
          content: SingleChildScrollView(
            child: SelectableText(
              csv,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.copy),
              label: const Text('Salin CSV'),
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(text: csv),
                );

                if (!ctx.mounted) return;

                Navigator.pop(ctx);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'CSV berhasil disalin. Tempelkan ke Excel atau Sheets.',
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}