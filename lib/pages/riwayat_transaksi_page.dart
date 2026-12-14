import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../database/database_helper.dart';
import '../models/transaksi.dart';

class RiwayatTransaksiPage extends StatefulWidget {
  const RiwayatTransaksiPage({super.key});

  @override
  State<RiwayatTransaksiPage> createState() => _RiwayatTransaksiPageState();
}

class _RiwayatTransaksiPageState extends State<RiwayatTransaksiPage> {
  final DatabaseHelper db = DatabaseHelper.instance;

  List<Transaksi> daftarTransaksi = [];

  bool sedangMemuat = true;
  String? pesanError;

  final formatRupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  final formatTanggal = DateFormat('dd MMMM yyyy, HH:mm', 'id_ID');

  @override
  void initState() {
    super.initState();
    muatRiwayat();
  }

  Future<void> muatRiwayat() async {
    setState(() {
      sedangMemuat = true;
      pesanError = null;
    });

    try {
      final hasil = await db.getAllTransaksi();

      if (!mounted) return;

      setState(() {
        daftarTransaksi = hasil;
        sedangMemuat = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        sedangMemuat = false;
        pesanError = 'Gagal memuat riwayat transaksi: $e';
      });
    }
  }

  String tampilkanTanggal(String tanggal) {
    try {
      final parsed = DateTime.parse(tanggal);
      return formatTanggal.format(parsed);
    } catch (_) {
      return tanggal;
    }
  }

  Future<void> tampilkanDetail(Transaksi transaksi) async {
    if (transaksi.id == null) {
      tampilPesan('ID transaksi tidak ditemukan');
      return;
    }

    try {
      final details = await db.getDetailTransaksi(transaksi.id!);

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text(
              'Detail Transaksi',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            content: SizedBox(
              width: 450,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Faktur: ${transaksi.nomorFaktur}'),
                    const SizedBox(height: 6),
                    Text(tampilkanTanggal(transaksi.tanggalTransaksi)),
                    const Divider(height: 24),
                    const Text(
                      'Daftar Produk',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    if (details.isEmpty)
                      const Text('Tidak ada detail produk.')
                    else
                      ...details.map((item) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.namaProduk,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      '${item.jumlahQty} x '
                                      '${formatRupiah.format(item.hargaSatuan)}',
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                formatRupiah.format(item.subtotal),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    const Divider(height: 24),
                    _barisInfo('Total Item', '${transaksi.totalItem}'),
                    _barisInfo(
                      'Total Belanja',
                      formatRupiah.format(transaksi.totalBelanja),
                    ),
                    _barisInfo(
                      'Nominal Bayar',
                      formatRupiah.format(transaksi.nominalBayar),
                    ),
                    _barisInfo(
                      'Kembalian',
                      formatRupiah.format(transaksi.nominalKembali),
                    ),
                    _barisInfo('Metode', transaksi.metodePembayaran),
                    _barisInfo('Status', transaksi.statusTransaksi),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Tutup'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) return;
      tampilPesan('Gagal memuat detail transaksi: $e');
    }
  }

  Widget _barisInfo(String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              nilai,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void tampilPesan(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  Widget kartuTransaksi(Transaksi transaksi) {
    return Card(
      margin: const EdgeInsets.only(left: 12, right: 12, bottom: 10),
      elevation: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => tampilkanDetail(transaksi),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.receipt_long, color: Color(0xFF173B73)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      transaksi.nomorFaktur,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      transaksi.statusTransaksi,
                      style: TextStyle(
                        color: Colors.green.shade800,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                tampilkanTanggal(transaksi.tanggalTransaksi),
                style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.person_outline, size: 17),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      transaksi.namaPelanggan ?? 'Pelanggan Umum',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  const Icon(Icons.badge_outlined, size: 17),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      transaksi.namaKaryawan ??
                          'Kasir ID ${transaksi.idKaryawan}',
                    ),
                  ),
                ],
              ),
              const Divider(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${transaksi.totalItem} item • '
                    '${transaksi.metodePembayaran}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  Text(
                    formatRupiah.format(transaksi.totalBelanja),
                    style: const TextStyle(
                      color: Color(0xFF173B73),
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Lihat Detail →',
                  style: TextStyle(
                    color: Color(0xFF173B73),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text(
          'Riwayat Transaksi',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF173B73),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            onPressed: sedangMemuat ? null : muatRiwayat,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: sedangMemuat
          ? const Center(child: CircularProgressIndicator())
          : pesanError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 12),
                    Text(pesanError!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: muatRiwayat,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : daftarTransaksi.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 70,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Belum Ada Transaksi',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Transaksi yang berhasil akan muncul di sini.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: muatRiwayat,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Muat Ulang'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: muatRiwayat,
              child: ListView(
                padding: const EdgeInsets.only(top: 12, bottom: 20),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Text(
                      '${daftarTransaksi.length} transaksi ditemukan',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF173B73),
                      ),
                    ),
                  ),
                  ...daftarTransaksi.map(kartuTransaksi),
                ],
              ),
            ),
    );
  }
}
