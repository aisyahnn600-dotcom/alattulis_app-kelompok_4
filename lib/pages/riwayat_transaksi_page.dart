import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../database/database_helper.dart';
import '../models/transaksi.dart';
import '../helpers/thermal_receipt_helper.dart';

class RiwayatTransaksiPage extends StatefulWidget {
  const RiwayatTransaksiPage({super.key});

  @override
  State<RiwayatTransaksiPage> createState() =>
      _RiwayatTransaksiPageState();
}

class _RiwayatTransaksiPageState
    extends State<RiwayatTransaksiPage> {
  final DatabaseHelper db = DatabaseHelper.instance;

  List<Transaksi> daftarTransaksi = [];

  List<Map<String, dynamic>> topProduk = [];

  bool sedangMemuat = true;
  String? pesanError;

  final formatRupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  final formatTanggal = DateFormat(
    'dd MMMM yyyy, HH:mm',
    'id_ID',
  );

  @override
  void initState() {
    super.initState();
    muatRiwayat();
  }

  // ==========================================
  // MEMUAT RIWAYAT DAN ANALITIK PRODUK
  // ==========================================

  Future<void> muatRiwayat() async {
    if (!mounted) return;

    setState(() {
      sedangMemuat = true;
      pesanError = null;
    });

    try {
      final hasil = await db.getAllTransaksi();

      final hasilTopProduk =
          await db.getTopProdukTerlaris(limit: 5);

      if (!mounted) return;

      setState(() {
        daftarTransaksi = hasil;
        topProduk = hasilTopProduk;
        sedangMemuat = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        sedangMemuat = false;
        pesanError =
            'Gagal memuat riwayat transaksi: $e';
      });
    }
  }

  // Mengambil transaksi yang berhasil
  List<Transaksi> get transaksiSelesai {
    return daftarTransaksi.where((transaksi) {
      return transaksi.statusTransaksi.toUpperCase() ==
          'SELESAI';
    }).toList();
  }

  // Menghitung total omzet
  double get totalOmzet {
    return transaksiSelesai.fold<double>(
      0,
      (total, transaksi) =>
          total + transaksi.totalBelanja,
    );
  }

  // Menghitung jumlah barang terjual
  int get totalBarangTerjual {
    return transaksiSelesai.fold<int>(
      0,
      (total, transaksi) =>
          total + transaksi.totalItem,
    );
  }

  String tampilkanTanggal(String tanggal) {
    try {
      final parsed = DateTime.parse(tanggal);
      return formatTanggal.format(parsed);
    } catch (_) {
      return tanggal;
    }
  }

  void tampilPesan(String pesan) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan)),
    );
  }

  // ==========================================
  // EKSPOR LAPORAN CSV
  // ==========================================

  Future<void> eksporCsv() async {
    if (daftarTransaksi.isEmpty) {
      tampilPesan(
        'Belum ada transaksi untuk diekspor',
      );
      return;
    }

    try {
      await ThermalReceiptHelper.showCsvPreviewDialog(
        context,
        daftarTransaksi,
      );
    } catch (e) {
      tampilPesan('Gagal membuka laporan CSV: $e');
    }
  }

  // ==========================================
  // DETAIL TRANSAKSI DAN STRUK THERMAL
  // ==========================================

  Future<void> tampilkanDetail(
    Transaksi transaksi,
  ) async {
    if (transaksi.id == null) {
      tampilPesan('ID transaksi tidak ditemukan');
      return;
    }

    try {
      final details =
          await db.getDetailTransaksi(transaksi.id!);

      if (!mounted) return;

      final bukaStruk = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),

            title: const Text(
              'Detail Transaksi',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),

            content: SizedBox(
              width: 450,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Faktur: ${transaksi.nomorFaktur}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      tampilkanTanggal(
                        transaksi.tanggalTransaksi,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      'Kasir: ${transaksi.namaKaryawan ?? 'Kasir ID ${transaksi.idKaryawan}'}',
                    ),

                    const SizedBox(height: 6),

                    Text(
                      'Pelanggan: ${transaksi.namaPelanggan ?? 'Pelanggan Umum'}',
                    ),

                    const Divider(height: 24),

                    const Text(
                      'Daftar Produk',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    if (details.isEmpty)
                      const Text(
                        'Tidak ada detail produk.',
                      )
                    else
                      ...details.map((item) {
                        return Padding(
                          padding: const EdgeInsets.only(
                            bottom: 12,
                          ),

                          child: Row(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,

                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment
                                          .start,

                                  children: [
                                    Text(
                                      item.namaProduk,
                                      style:
                                          const TextStyle(
                                        fontWeight:
                                            FontWeight.w600,
                                      ),
                                    ),

                                    Text(
                                      '${item.jumlahQty} x '
                                      '${formatRupiah.format(item.hargaSatuan)}',
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(width: 8),

                              Text(
                                formatRupiah.format(
                                  item.subtotal,
                                ),
                                style: const TextStyle(
                                  fontWeight:
                                      FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),

                    const Divider(height: 24),

                    _barisInfo(
                      'Total Item',
                      '${transaksi.totalItem}',
                    ),

                    _barisInfo(
                      'Total Belanja',
                      formatRupiah.format(
                        transaksi.totalBelanja,
                      ),
                    ),

                    _barisInfo(
                      'Nominal Bayar',
                      formatRupiah.format(
                        transaksi.nominalBayar,
                      ),
                    ),

                    _barisInfo(
                      'Kembalian',
                      formatRupiah.format(
                        transaksi.nominalKembali,
                      ),
                    ),

                    _barisInfo(
                      'Metode',
                      transaksi.metodePembayaran,
                    ),

                    _barisInfo(
                      'Status',
                      transaksi.statusTransaksi,
                    ),
                  ],
                ),
              ),
            ),

            actions: [
              SizedBox(
                width: double.infinity,

                child: ElevatedButton.icon(
                  onPressed: details.isEmpty
                      ? null
                      : () {
                          Navigator.pop(
                            dialogContext,
                            true,
                          );
                        },

                  icon: const Icon(Icons.receipt_long),

                  label: const Text(
                    'Struk Thermal 58mm',
                  ),

                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        const Color(0xFF173B73),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(12),
                  ),
                ),
              ),

              SizedBox(
                width: double.infinity,

                child: TextButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                      false,
                    );
                  },
                  child: const Text('Tutup'),
                ),
              ),
            ],
          );
        },
      );

      if (!mounted) return;

      if (bukaStruk == true) {
        await ThermalReceiptHelper
            .showThermalPreviewDialog(
          context,
          transaksi: transaksi,
          details: details,
        );
      }
    } catch (e) {
      tampilPesan(
        'Gagal membuka detail atau struk: $e',
      );
    }
  }

  Widget _barisInfo(String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 4,
      ),

      child: Row(
        mainAxisAlignment:
            MainAxisAlignment.spaceBetween,

        children: [
          Text(label),

          const SizedBox(width: 12),

          Flexible(
            child: Text(
              nilai,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // RINGKASAN PENJUALAN
  // ==========================================

  Widget _buildRingkasanPenjualan() {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        12,
        0,
        12,
        12,
      ),

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF173B73),
            Color(0xFF3478C8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),

        borderRadius: BorderRadius.circular(16),

        boxShadow: [
          BoxShadow(
            color: Colors.blue.withAlpha(35),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.analytics_outlined,
                color: Colors.white,
              ),

              SizedBox(width: 8),

              Text(
                'Ringkasan Penjualan',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          const Text(
            'Total Omzet',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            formatRupiah.format(totalOmzet),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 16),

          const Divider(color: Colors.white30),

          const SizedBox(height: 8),

          Row(
            children: [
              Expanded(
                child: _itemRingkasan(
                  Icons.receipt_long,
                  '${transaksiSelesai.length}',
                  'Transaksi',
                ),
              ),

              Expanded(
                child: _itemRingkasan(
                  Icons.shopping_bag_outlined,
                  '$totalBarangTerjual',
                  'Barang Terjual',
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          const Text(
            'Berdasarkan seluruh transaksi selesai',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemRingkasan(
    IconData ikon,
    String nilai,
    String label,
  ) {
    return Row(
      children: [
        Icon(
          ikon,
          color: Colors.white,
          size: 27,
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              Text(
                nilai,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              Text(
                label,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================
  // ANALITIK TOP 5 PRODUK TERLARIS
  // ==========================================

  Widget _buildTopProduk() {
    return Card(
      margin: const EdgeInsets.fromLTRB(
        12,
        0,
        12,
        12,
      ),

      elevation: 1,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [
            const Row(
              children: [
                Icon(
                  Icons.emoji_events,
                  color: Colors.orange,
                  size: 27,
                ),

                SizedBox(width: 8),

                Expanded(
                  child: Text(
                    'Top 5 Produk Terlaris',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF173B73),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 5),

            const Text(
              'Berdasarkan jumlah produk terjual',
              style: TextStyle(
                color: Colors.black54,
                fontSize: 12,
              ),
            ),

            const Divider(height: 24),

            if (topProduk.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(
                  vertical: 16,
                ),

                child: Center(
                  child: Text(
                    'Belum ada data produk terlaris.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey,
                    ),
                  ),
                ),
              )
            else
              ...List.generate(
                topProduk.length,
                (index) {
                  final produk = topProduk[index];

                  final nama =
                      produk['nama_produk']
                              ?.toString() ??
                          'Produk';

                  final jumlah =
                      (produk['total_terjual'] as num?)
                              ?.toInt() ??
                          0;

                  final pendapatan =
                      (produk['total_pendapatan']
                                  as num?)
                              ?.toDouble() ??
                          0.0;

                  final jumlahTertinggi =
                      (topProduk.first['total_terjual']
                                  as num?)
                              ?.toDouble() ??
                          1.0;

                  final double progress =
                      jumlahTertinggi > 0
                          ? (jumlah / jumlahTertinggi)
                              .clamp(0.0, 1.0)
                              .toDouble()
                          : 0.0;

                  final Color warnaPeringkat;

                  if (index == 0) {
                    warnaPeringkat =
                        Colors.orange.shade700;
                  } else if (index == 1) {
                    warnaPeringkat =
                        Colors.blueGrey.shade500;
                  } else if (index == 2) {
                    warnaPeringkat =
                        Colors.brown.shade400;
                  } else {
                    warnaPeringkat =
                        const Color(0xFF173B73);
                  }

                  return Padding(
                    padding: const EdgeInsets.only(
                      bottom: 16,
                    ),

                    child: Row(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,

                      children: [
                        CircleAvatar(
                          radius: 17,
                          backgroundColor:
                              warnaPeringkat,

                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight:
                                  FontWeight.bold,
                            ),
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,

                            children: [
                              Text(
                                nama,
                                maxLines: 2,
                                overflow:
                                    TextOverflow.ellipsis,

                                style: const TextStyle(
                                  fontWeight:
                                      FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),

                              const SizedBox(height: 5),

                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '$jumlah terjual',
                                      style:
                                          const TextStyle(
                                        color:
                                            Colors.black54,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),

                                  Text(
                                    formatRupiah.format(
                                      pendapatan,
                                    ),

                                    style:
                                        const TextStyle(
                                      color:
                                          Color(0xFF173B73),
                                      fontWeight:
                                          FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 8),

                              ClipRRect(
                                borderRadius:
                                    BorderRadius.circular(
                                  8,
                                ),

                                child:
                                    LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 7,
                                  backgroundColor:
                                      Colors.grey.shade200,

                                  valueColor:
                                      AlwaysStoppedAnimation<
                                          Color>(
                                    warnaPeringkat,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // TOMBOL EKSPOR CSV
  // ==========================================

  Widget _buildTombolCsv() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        12,
        0,
        12,
        12,
      ),

      child: SizedBox(
        width: double.infinity,

        child: ElevatedButton.icon(
          onPressed: daftarTransaksi.isEmpty
              ? null
              : eksporCsv,

          icon: const Icon(Icons.download),

          label: const Text(
            'Ekspor Laporan CSV',
          ),

          style: ElevatedButton.styleFrom(
            backgroundColor:
                const Color(0xFF15803D),

            foregroundColor: Colors.white,

            padding: const EdgeInsets.all(14),

            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // KARTU RIWAYAT TRANSAKSI
  // ==========================================

  Widget kartuTransaksi(Transaksi transaksi) {
    final bool selesai =
        transaksi.statusTransaksi.toUpperCase() ==
            'SELESAI';

    return Card(
      margin: const EdgeInsets.only(
        left: 12,
        right: 12,
        bottom: 10,
      ),

      elevation: 1,

      child: InkWell(
        borderRadius: BorderRadius.circular(12),

        onTap: () => tampilkanDetail(transaksi),

        child: Padding(
          padding: const EdgeInsets.all(14),

          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              Row(
                children: [
                  const Icon(
                    Icons.receipt_long,
                    color: Color(0xFF173B73),
                  ),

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
                    padding:
                        const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),

                    decoration: BoxDecoration(
                      color: selesai
                          ? Colors.green.shade50
                          : Colors.orange.shade50,

                      borderRadius:
                          BorderRadius.circular(20),
                    ),

                    child: Text(
                      transaksi.statusTransaksi,

                      style: TextStyle(
                        color: selesai
                            ? Colors.green.shade800
                            : Colors.orange.shade800,

                        fontSize: 11,

                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              Text(
                tampilkanTanggal(
                  transaksi.tanggalTransaksi,
                ),

                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 12,
                ),
              ),

              const SizedBox(height: 10),

              Row(
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: 17,
                  ),

                  const SizedBox(width: 5),

                  Expanded(
                    child: Text(
                      transaksi.namaPelanggan ??
                          'Pelanggan Umum',

                      maxLines: 1,

                      overflow:
                          TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 5),

              Row(
                children: [
                  const Icon(
                    Icons.badge_outlined,
                    size: 17,
                  ),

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
                mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,

                children: [
                  Expanded(
                    child: Text(
                      '${transaksi.totalItem} item • '
                      '${transaksi.metodePembayaran}',

                      style: const TextStyle(
                        fontSize: 12,
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  Text(
                    formatRupiah.format(
                      transaksi.totalBelanja,
                    ),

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

  // ==========================================
  // TAMPILAN KETIKA BELUM ADA TRANSAKSI
  // ==========================================

  Widget _buildDataKosong() {
    return Padding(
      padding: const EdgeInsets.all(24),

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

            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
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
    );
  }

  // ==========================================
  // TAMPILAN ERROR
  // ==========================================

  Widget _buildError() {
    return Center(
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

            Text(
              pesanError ?? 'Terjadi kesalahan',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 12),

            ElevatedButton.icon(
              onPressed: muatRiwayat,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // TAMPILAN UTAMA
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),

      appBar: AppBar(
        title: const Text(
          'Riwayat Transaksi',

          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),

        backgroundColor: const Color(0xFF173B73),

        iconTheme: const IconThemeData(
          color: Colors.white,
        ),

        actions: [
          IconButton(
            tooltip: 'Ekspor CSV',

            onPressed:
                sedangMemuat ||
                        pesanError != null ||
                        daftarTransaksi.isEmpty
                    ? null
                    : eksporCsv,

            icon: const Icon(Icons.download),
          ),

          IconButton(
            tooltip: 'Muat Ulang',

            onPressed:
                sedangMemuat ? null : muatRiwayat,

            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: sedangMemuat
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : pesanError != null
              ? _buildError()
              : RefreshIndicator(
                  onRefresh: muatRiwayat,

                  child: ListView(
                    physics:
                        const AlwaysScrollableScrollPhysics(),

                    padding: const EdgeInsets.only(
                      top: 12,
                      bottom: 20,
                    ),

                    children: [
                      // Ringkasan penjualan
                      _buildRingkasanPenjualan(),

                      // Analitik produk terlaris
                      _buildTopProduk(),

                      // Ekspor laporan CSV
                      _buildTombolCsv(),

                      // Judul riwayat transaksi
                      Padding(
                        padding:
                            const EdgeInsets.fromLTRB(
                          16,
                          4,
                          16,
                          12,
                        ),

                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Riwayat Transaksi',

                                style: TextStyle(
                                  fontWeight:
                                      FontWeight.bold,

                                  color:
                                      Color(0xFF173B73),

                                  fontSize: 16,
                                ),
                              ),
                            ),

                            Text(
                              '${daftarTransaksi.length} transaksi',

                              style: const TextStyle(
                                color: Colors.black54,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (daftarTransaksi.isEmpty)
                        _buildDataKosong()
                      else
                        ...daftarTransaksi.map(
                          kartuTransaksi,
                        ),
                    ],
                  ),
                ),
    );
  }
}