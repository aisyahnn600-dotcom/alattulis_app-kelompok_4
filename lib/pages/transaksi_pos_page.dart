import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/database_helper.dart';
import '../models/produk.dart';
import '../models/cart_item.dart';
import '../models/pelanggan.dart';
import '../models/transaksi.dart';
import '../helpers/thermal_receipt_helper.dart';

class TransaksiPosPage extends StatefulWidget {
  const TransaksiPosPage({super.key});

  @override
  State<TransaksiPosPage> createState() =>
      _TransaksiPosPageState();
}

class _TransaksiPosPageState extends State<TransaksiPosPage> {
  final DatabaseHelper db = DatabaseHelper.instance;

  final TextEditingController pencarianController =
      TextEditingController();

  final TextEditingController pembayaranController =
      TextEditingController();

  List<Produk> daftarProduk = [];
  List<Pelanggan> daftarPelanggan = [];

  final Map<int, CartItem> keranjang = {};

  String kategoriDipilih = 'Semua';
  String metodePembayaran = 'Tunai';
  String namaKasir = 'Ahmad Kasir';

  int idKasir = 1;
  Pelanggan? pelangganDipilih;

  bool sedangMemuat = true;
  bool sedangMenyimpan = false;

  final List<String> kategori = [
    'Semua',
    'Buku',
    'Alat Tulis',
    'Perlengkapan',
  ];

  final formatRupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    muatData();
  }

  @override
  void dispose() {
    pencarianController.dispose();
    pembayaranController.dispose();
    super.dispose();
  }

  // Menghitung harga setelah diskon
  double hargaSetelahDiskon(Produk produk) {
    return produk.harga *
        (1 - produk.diskonPersen / 100);
  }

  // Memuat data produk dan pelanggan
  Future<void> muatData() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final hasilProduk = await db.ambilSemuaProduk();
      final hasilPelanggan = await db.getAllPelanggan();

      if (!mounted) return;

      setState(() {
        daftarProduk = hasilProduk;
        daftarPelanggan = hasilPelanggan;

        idKasir = prefs.getInt('id_kasir_aktif') ?? 1;

        namaKasir =
            prefs.getString('nama_kasir_aktif') ??
                'Ahmad Kasir';

        sedangMemuat = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        sedangMemuat = false;
      });

      tampilPesan('Gagal memuat data: $e');
    }
  }

  void tampilPesan(String pesan) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan)),
    );
  }

  // Filter produk berdasarkan kategori dan pencarian
  List<Produk> get produkTersaring {
    final kataKunci =
        pencarianController.text.toLowerCase();

    return daftarProduk.where((produk) {
      final cocokKategori =
          kategoriDipilih == 'Semua' ||
              produk.kategori == kategoriDipilih;

      final cocokPencarian =
          produk.nama.toLowerCase().contains(kataKunci);

      return cocokKategori && cocokPencarian;
    }).toList();
  }

  // Menghitung total belanja
  double get totalBelanja {
    return keranjang.values.fold(
      0,
      (total, item) =>
          total +
          (hargaSetelahDiskon(item.produk) *
              item.kuantiti),
    );
  }

  // Menghitung total item
  int get totalItem {
    return keranjang.values.fold(
      0,
      (total, item) => total + item.kuantiti,
    );
  }

  // Menambahkan produk ke keranjang
  void tambahKeKeranjang(Produk produk) {
    if (sedangMenyimpan) return;

    if (produk.stok <= 0) {
      tampilPesan('Stok produk tidak tersedia');
      return;
    }

    setState(() {
      final id = produk.id;

      if (keranjang.containsKey(id)) {
        final item = keranjang[id]!;

        if (item.kuantiti < produk.stok) {
          item.kuantiti++;
        } else {
          tampilPesan(
            'Jumlah melebihi stok tersedia',
          );
        }
      } else {
        keranjang[id] = CartItem(
          produk: produk,
          kuantiti: 1,
        );
      }
    });
  }

  // Mengurangi jumlah produk
  void kurangiDariKeranjang(int id) {
    if (sedangMenyimpan) return;

    setState(() {
      final item = keranjang[id];

      if (item == null) return;

      if (item.kuantiti > 1) {
        item.kuantiti--;
      } else {
        keranjang.remove(id);
      }
    });
  }

  // Menghapus produk dari keranjang
  void hapusDariKeranjang(int id) {
    if (sedangMenyimpan) return;

    setState(() {
      keranjang.remove(id);
    });
  }

  // Mengosongkan keranjang
  void kosongkanKeranjang() {
    if (sedangMenyimpan) return;

    setState(() {
      keranjang.clear();
      pelangganDipilih = null;
    });
  }

  // Memilih pelanggan
  Future<void> pilihPelanggan() async {
    if (sedangMenyimpan) return;

    final hasil = await showModalBottomSheet<Pelanggan?>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Material(
            child: ListView(
              shrinkWrap: true,
              children: [
                const ListTile(
                  title: Text(
                    'Pilih Pelanggan',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                ListTile(
                  leading: const Icon(
                    Icons.person_outline,
                  ),
                  title: const Text('Pelanggan Umum'),
                  onTap: () {
                    Navigator.pop(sheetContext, null);
                  },
                ),

                ...daftarPelanggan.map(
                  (pelanggan) => ListTile(
                    leading: const Icon(Icons.person),
                    title: Text(
                      pelanggan.namaPelanggan,
                    ),
                    subtitle: Text(pelanggan.nomorWa),
                    onTap: () {
                      Navigator.pop(
                        sheetContext,
                        pelanggan,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted) return;

    setState(() {
      pelangganDipilih = hasil;
    });
  }

  // ==========================================
  // PROSES PEMBAYARAN
  // ==========================================

  Future<void> prosesPembayaran() async {
    if (sedangMenyimpan) return;

    if (keranjang.isEmpty) {
      tampilPesan('Keranjang masih kosong');
      return;
    }

    pembayaranController.clear();
    metodePembayaran = 'Tunai';

    final formKey = GlobalKey<FormState>();

    final berhasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final nominalBayar =
                double.tryParse(
                  pembayaranController.text,
                ) ??
                0;

            final kembalian =
                nominalBayar - totalBelanja;

            return AlertDialog(
              title: const Text(
                'Pembayaran Transaksi',
              ),

              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total: '
                        '${formatRupiah.format(totalBelanja)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),

                      const SizedBox(height: 16),

                      const Text('Metode Pembayaran'),

                      DropdownButtonFormField<String>(
                        initialValue: metodePembayaran,
                        items: const [
                          DropdownMenuItem(
                            value: 'Tunai',
                            child: Text('Tunai'),
                          ),
                          DropdownMenuItem(
                            value: 'QRIS',
                            child: Text('QRIS'),
                          ),
                          DropdownMenuItem(
                            value: 'Transfer',
                            child: Text('Transfer'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;

                          setDialogState(() {
                            metodePembayaran = value;
                          });
                        },
                      ),

                      const SizedBox(height: 12),

                      TextFormField(
                        controller:
                            pembayaranController,

                        keyboardType:
                            const TextInputType
                                .numberWithOptions(
                          decimal: true,
                        ),

                        decoration:
                            const InputDecoration(
                          labelText:
                              'Nominal Pembayaran',
                          prefixText: 'Rp ',
                          border: OutlineInputBorder(),
                        ),

                        onChanged: (_) {
                          setDialogState(() {});
                        },

                        validator: (value) {
                          final nominal =
                              double.tryParse(
                            value ?? '',
                          );

                          if (nominal == null ||
                              !nominal.isFinite) {
                            return 'Masukkan nominal pembayaran';
                          }

                          if (nominal < totalBelanja) {
                            return 'Pembayaran belum mencukupi';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 12),

                      Text(
                        'Kembalian: '
                        '${formatRupiah.format(kembalian < 0 ? 0 : kembalian)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                      false,
                    );
                  },
                  child: const Text('Batal'),
                ),

                ElevatedButton(
                  onPressed: () {
                    if (formKey.currentState!
                        .validate()) {
                      Navigator.pop(
                        dialogContext,
                        true,
                      );
                    }
                  },
                  child: const Text('Bayar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (berhasil != true || !mounted) return;

    await simpanTransaksi();
  }

  // ==========================================
  // SIMPAN TRANSAKSI DAN STRUK THERMAL
  // ==========================================

  Future<void> simpanTransaksi() async {
    if (sedangMenyimpan || keranjang.isEmpty) {
      return;
    }

    setState(() {
      sedangMenyimpan = true;
    });

    bool transaksiTersimpan = false;

    try {
      final nominalBayar =
          double.tryParse(
            pembayaranController.text,
          ) ??
          0;

      final totalSelesai = totalBelanja;
      final jumlahItemSelesai = totalItem;

      final nomorFaktur =
          await db.generateNomorFaktur();

      final transaksi = Transaksi(
        nomorFaktur: nomorFaktur,

        tanggalTransaksi:
            DateTime.now().toIso8601String(),

        idKaryawan: idKasir,
        idPelanggan: pelangganDipilih?.id,

        totalItem: jumlahItemSelesai,
        totalBelanja: totalSelesai,

        nominalBayar: nominalBayar,

        nominalKembali:
            nominalBayar - totalSelesai,

        metodePembayaran: metodePembayaran,

        namaKaryawan: namaKasir,

        namaPelanggan:
            pelangganDipilih?.namaPelanggan ??
                'Pelanggan Umum',
      );

      final details = keranjang.values.map((item) {
        final hargaSatuan =
            hargaSetelahDiskon(item.produk);

        return DetailTransaksi(
          idTransaksi: 0,
          idProduk: item.produk.id,
          namaProduk: item.produk.nama,
          hargaSatuan: hargaSatuan,
          jumlahQty: item.kuantiti,
          subtotal: hargaSatuan * item.kuantiti,
        );
      }).toList();

      // Simpan transaksi ke database SQLite
      await db.simpanTransaksi(
        transaksi,
        details,
      );

      transaksiTersimpan = true;

      if (!mounted) return;

      setState(() {
        keranjang.clear();
        pelangganDipilih = null;
      });

      pembayaranController.clear();

      // Dialog transaksi berhasil
      final bukaStruk = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(16),
            ),

            title: const Column(
              children: [
                Icon(
                  Icons.check_circle,
                  color: Colors.green,
                  size: 60,
                ),

                SizedBox(height: 12),

                Text(
                  'Transaksi Berhasil',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    'Nomor Faktur: $nomorFaktur',
                  ),

                  const SizedBox(height: 8),

                  Text('Kasir: $namaKasir'),

                  const SizedBox(height: 8),

                  Text(
                    'Pelanggan: '
                    '${transaksi.namaPelanggan}',
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Jumlah Item: $jumlahItemSelesai',
                  ),

                  const Divider(),

                  Text(
                    'Total Belanja: '
                    '${formatRupiah.format(totalSelesai)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Pembayaran: '
                    '${formatRupiah.format(nominalBayar)}',
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Kembalian: '
                    '${formatRupiah.format(nominalBayar - totalSelesai)}',
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Metode: $metodePembayaran',
                  ),
                ],
              ),
            ),

            actions: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                      true,
                    );
                  },

                  icon: const Icon(
                    Icons.receipt_long,
                  ),

                  label: const Text(
                    'Struk Thermal 58mm',
                  ),

                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        const Color(0xFF1E3A8A),
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.all(12),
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
                  child: const Text('Selesai'),
                ),
              ),
            ],
          );
        },
      );

      if (!mounted) return;

      // Preview struk thermal 58mm
      if (bukaStruk == true) {
        try {
          await ThermalReceiptHelper
              .showThermalPreviewDialog(
            context,
            transaksi: transaksi,
            details: details,
          );
        } catch (e) {
          if (mounted) {
            tampilPesan(
              'Transaksi tersimpan, '
              'tetapi struk gagal dibuka: $e',
            );
          }
        }
      }
    } catch (e) {
      if (!mounted) return;

      tampilPesan(
        transaksiTersimpan
            ? 'Transaksi tersimpan, tetapi terjadi kesalahan: $e'
            : 'Transaksi gagal: $e',
      );
    } finally {
      if (mounted) {
        if (transaksiTersimpan) {
          await muatData();
        }

        if (mounted) {
          setState(() {
            sedangMenyimpan = false;
          });
        }
      }
    }
  }

  // ==========================================
  // TAMPILAN HALAMAN TRANSAKSI POS
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),

      appBar: AppBar(
        title: const Text(
          'Transaksi Kasir POS',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),

        backgroundColor: const Color(0xFF1E3A8A),

        iconTheme: const IconThemeData(
          color: Colors.white,
        ),

        actions: [
          if (keranjang.isNotEmpty)
            IconButton(
              tooltip: 'Kosongkan Keranjang',

              icon: const Icon(Icons.delete_sweep),

              onPressed: sedangMenyimpan
                  ? null
                  : () {
                      showDialog<void>(
                        context: context,
                        builder: (dialogContext) {
                          return AlertDialog(
                            title: const Text(
                              'Kosongkan Keranjang?',
                            ),

                            content: const Text(
                              'Semua barang dalam '
                              'keranjang akan dihapus.',
                            ),

                            actions: [
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(
                                    dialogContext,
                                  );
                                },
                                child: const Text(
                                  'Batal',
                                ),
                              ),

                              ElevatedButton(
                                onPressed: () {
                                  Navigator.pop(
                                    dialogContext,
                                  );

                                  kosongkanKeranjang();
                                },
                                child: const Text(
                                  'Kosongkan',
                                ),
                              ),
                            ],
                          );
                        },
                      );
                    },
            ),
        ],
      ),

      body: sedangMemuat
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),

                  child: Column(
                    children: [
                      // Informasi kasir dan pelanggan
                      Row(
                        children: [
                          const Icon(Icons.person),

                          const SizedBox(width: 8),

                          Expanded(
                            child: Text(
                              'Kasir: $namaKasir',
                              style: const TextStyle(
                                fontWeight:
                                    FontWeight.bold,
                              ),
                            ),
                          ),

                          TextButton.icon(
                            onPressed: sedangMenyimpan
                                ? null
                                : pilihPelanggan,

                            icon: const Icon(
                              Icons.people,
                            ),

                            label: Text(
                              pelangganDipilih
                                      ?.namaPelanggan ??
                                  'Pilih Pelanggan',
                            ),
                          ),
                        ],
                      ),

                      // Pencarian produk
                      TextField(
                        controller:
                            pencarianController,

                        decoration: InputDecoration(
                          hintText:
                              'Cari nama produk...',

                          prefixIcon: const Icon(
                            Icons.search,
                          ),

                          suffixIcon: IconButton(
                            onPressed: () {
                              pencarianController
                                  .clear();

                              setState(() {});
                            },

                            icon: const Icon(
                              Icons.clear,
                            ),
                          ),

                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(
                              12,
                            ),
                          ),
                        ),

                        onChanged: (_) {
                          setState(() {});
                        },
                      ),

                      const SizedBox(height: 10),

                      // Filter kategori produk
                      SizedBox(
                        height: 42,

                        child: ListView(
                          scrollDirection:
                              Axis.horizontal,

                          children:
                              kategori.map((item) {
                            final aktif =
                                kategoriDipilih ==
                                    item;

                            return Padding(
                              padding:
                                  const EdgeInsets.only(
                                right: 8,
                              ),

                              child: ChoiceChip(
                                label: Text(item),

                                selected: aktif,

                                onSelected: (_) {
                                  setState(() {
                                    kategoriDipilih =
                                        item;
                                  });
                                },
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),

                // Daftar produk
                Expanded(
                  child: produkTersaring.isEmpty
                      ? const Center(
                          child: Text(
                            'Produk tidak ditemukan',
                          ),
                        )
                      : GridView.builder(
                          padding:
                              const EdgeInsets.symmetric(
                            horizontal: 12,
                          ),

                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 1.35,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                          ),

                          itemCount:
                              produkTersaring.length,

                          itemBuilder:
                              (context, index) {
                            final produk =
                                produkTersaring[index];

                            return Card(
                              child: InkWell(
                                borderRadius:
                                    BorderRadius.circular(
                                  12,
                                ),

                                onTap:
                                    produk.stok > 0 &&
                                            !sedangMenyimpan
                                        ? () {
                                            tambahKeKeranjang(
                                              produk,
                                            );
                                          }
                                        : null,

                                child: Padding(
                                  padding:
                                      const EdgeInsets.all(
                                    10,
                                  ),

                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment
                                            .start,

                                    mainAxisAlignment:
                                        MainAxisAlignment
                                            .spaceBetween,

                                    children: [
                                      Text(
                                        produk.nama,
                                        maxLines: 2,
                                        overflow:
                                            TextOverflow
                                                .ellipsis,

                                        style:
                                            const TextStyle(
                                          fontWeight:
                                              FontWeight
                                                  .bold,
                                        ),
                                      ),

                                      Text(
                                        formatRupiah
                                            .format(
                                          hargaSetelahDiskon(
                                            produk,
                                          ),
                                        ),

                                        style:
                                            const TextStyle(
                                          color: Color(
                                            0xFF1E3A8A,
                                          ),

                                          fontWeight:
                                              FontWeight
                                                  .bold,
                                        ),
                                      ),

                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment
                                                .spaceBetween,

                                        children: [
                                          Text(
                                            'Stok: ${produk.stok}',
                                          ),

                                          Icon(
                                            Icons
                                                .add_circle,

                                            color:
                                                produk.stok >
                                                        0
                                                    ? Colors
                                                        .blue
                                                    : Colors
                                                        .grey,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),

                // ==========================================
                // KERANJANG BELANJA
                // ==========================================

                Container(
                  padding: const EdgeInsets.all(14),

                  decoration: const BoxDecoration(
                    color: Colors.white,

                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 8,
                      ),
                    ],
                  ),

                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment
                                .spaceBetween,

                        children: [
                          Text(
                            'Keranjang ($totalItem item)',
                          ),

                          Text(
                            formatRupiah.format(
                              totalBelanja,
                            ),

                            style: const TextStyle(
                              fontWeight:
                                  FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),

                      if (keranjang.isNotEmpty)
                        SizedBox(
                          height: 100,

                          child: ListView(
                            children: keranjang.entries
                                .map((entry) {
                              final item = entry.value;

                              final subtotalItem =
                                  hargaSetelahDiskon(
                                        item.produk,
                                      ) *
                                      item.kuantiti;

                              return Material(
                                color:
                                    Colors.transparent,

                                child: ListTile(
                                  dense: true,

                                  contentPadding:
                                      EdgeInsets.zero,

                                  title: Text(
                                    item.produk.nama,
                                  ),

                                  subtitle: Text(
                                    formatRupiah.format(
                                      subtotalItem,
                                    ),
                                  ),

                                  trailing: Row(
                                    mainAxisSize:
                                        MainAxisSize.min,

                                    children: [
                                      IconButton(
                                        onPressed:
                                            sedangMenyimpan
                                                ? null
                                                : () {
                                                    kurangiDariKeranjang(
                                                      entry.key,
                                                    );
                                                  },

                                        icon: const Icon(
                                          Icons
                                              .remove_circle_outline,
                                        ),
                                      ),

                                      Text(
                                        '${item.kuantiti}',
                                      ),

                                      IconButton(
                                        onPressed:
                                            sedangMenyimpan
                                                ? null
                                                : () {
                                                    tambahKeKeranjang(
                                                      item.produk,
                                                    );
                                                  },

                                        icon: const Icon(
                                          Icons
                                              .add_circle_outline,
                                        ),
                                      ),

                                      IconButton(
                                        onPressed:
                                            sedangMenyimpan
                                                ? null
                                                : () {
                                                    hapusDariKeranjang(
                                                      entry.key,
                                                    );
                                                  },

                                        icon: const Icon(
                                          Icons
                                              .delete_outline,
                                          color:
                                              Colors.red,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),

                      const SizedBox(height: 8),

                      // Tombol proses pembayaran
                      SizedBox(
                        width: double.infinity,

                        child: ElevatedButton.icon(
                          onPressed:
                              keranjang.isEmpty ||
                                      sedangMenyimpan
                                  ? null
                                  : prosesPembayaran,

                          icon: sedangMenyimpan
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,

                                  child:
                                      CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.payment,
                                ),

                          label: Text(
                            sedangMenyimpan
                                ? 'Menyimpan Transaksi...'
                                : 'Proses Pembayaran',
                          ),

                          style:
                              ElevatedButton.styleFrom(
                            backgroundColor:
                                const Color(0xFF1E3A8A),

                            foregroundColor:
                                Colors.white,

                            padding:
                                const EdgeInsets.all(
                              14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}