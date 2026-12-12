import 'package:flutter/material.dart';

import '../database/database_helper.dart';

class TambahProdukPage extends StatefulWidget {
  const TambahProdukPage({super.key});

  @override
  State<TambahProdukPage> createState() => _TambahProdukPageState();
}

class _TambahProdukPageState extends State<TambahProdukPage> {
  final _formKey = GlobalKey<FormState>();

  final _namaController = TextEditingController();
  final _hargaController = TextEditingController();
  final _stokController = TextEditingController();
  final _gambarController = TextEditingController();

  String? _kategoriTerpilih;
  bool _sedangMenyimpan = false;

  final Color warnaUtama = const Color(0xFF1E3A8A);

  final List<String> kategoriProduk = ['Buku', 'Alat Tulis', 'Perlengkapan'];

  @override
  void dispose() {
    _namaController.dispose();
    _hargaController.dispose();
    _stokController.dispose();
    _gambarController.dispose();
    super.dispose();
  }

  // Fungsi menyimpan produk ke database SQLite
  Future<void> _simpanProduk() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final hargaText = _hargaController.text.replaceAll(RegExp(r'[^0-9]'), '');

    final harga = double.tryParse(hargaText);
    final stok = int.tryParse(_stokController.text.trim());

    if (harga == null || stok == null || _kategoriTerpilih == null) {
      return;
    }

    setState(() {
      _sedangMenyimpan = true;
    });

    try {
      await DatabaseHelper.instance.tambahProduk(
        nama: _namaController.text.trim(),
        kategori: _kategoriTerpilih!,
        harga: harga,
        stok: stok,
        gambarUrl: _gambarController.text.trim().isEmpty
            ? null
            : _gambarController.text.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Produk berhasil disimpan!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan produk: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _sedangMenyimpan = false;
        });
      }
    }
  }

  // Dekorasi kolom input
  InputDecoration _dekorasiInput(String label, IconData ikon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(ikon, color: warnaUtama),
      filled: true,
      fillColor: Colors.grey.shade50,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: warnaUtama, width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FC),

      appBar: AppBar(
        backgroundColor: warnaUtama,
        foregroundColor: Colors.white,
        title: const Text(
          'Tambah Produk',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),

            child: Card(
              elevation: 2,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),

              child: Padding(
                padding: const EdgeInsets.all(22),

                child: Form(
                  key: _formKey,

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      const Text(
                        'Informasi Barang',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E3A8A),
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        'Masukkan informasi produk ATK Mart.',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 14,
                        ),
                      ),

                      const SizedBox(height: 25),

                      // Nama produk
                      TextFormField(
                        controller: _namaController,
                        decoration: _dekorasiInput(
                          'Nama Barang',
                          Icons.inventory_2_outlined,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Nama barang wajib diisi';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 18),

                      // Kategori produk
                      DropdownButtonFormField<String>(
                        initialValue: _kategoriTerpilih,
                        decoration: _dekorasiInput(
                          'Kategori Barang',
                          Icons.category_outlined,
                        ),
                        items: kategoriProduk.map((kategori) {
                          return DropdownMenuItem(
                            value: kategori,
                            child: Text(kategori),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _kategoriTerpilih = value;
                          });
                        },
                        validator: (value) {
                          if (value == null) {
                            return 'Pilih kategori barang';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 18),

                      // Harga produk
                      TextFormField(
                        controller: _hargaController,
                        keyboardType: TextInputType.number,
                        decoration: _dekorasiInput(
                          'Harga Barang (Rp)',
                          Icons.payments_outlined,
                        ),
                        validator: (value) {
                          final angka = (value ?? '').replaceAll(
                            RegExp(r'[^0-9]'),
                            '',
                          );

                          final harga = int.tryParse(angka);

                          if (harga == null || harga <= 0) {
                            return 'Masukkan harga yang valid';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 18),

                      // Stok produk
                      TextFormField(
                        controller: _stokController,
                        keyboardType: TextInputType.number,
                        decoration: _dekorasiInput(
                          'Jumlah Stok',
                          Icons.warehouse_outlined,
                        ),
                        validator: (value) {
                          final stok = int.tryParse((value ?? '').trim());

                          if (stok == null || stok < 0) {
                            return 'Masukkan jumlah stok yang valid';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 18),

                      // URL gambar
                      TextFormField(
                        controller: _gambarController,
                        keyboardType: TextInputType.url,
                        decoration: _dekorasiInput(
                          'URL Gambar (Opsional)',
                          Icons.image_outlined,
                        ),
                      ),

                      const SizedBox(height: 30),

                      // Tombol simpan
                      SizedBox(
                        width: double.infinity,
                        height: 52,

                        child: ElevatedButton.icon(
                          onPressed: _sedangMenyimpan ? null : _simpanProduk,

                          icon: _sedangMenyimpan
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),

                          label: Text(
                            _sedangMenyimpan ? 'Menyimpan...' : 'Simpan Barang',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          style: ElevatedButton.styleFrom(
                            backgroundColor: warnaUtama,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
