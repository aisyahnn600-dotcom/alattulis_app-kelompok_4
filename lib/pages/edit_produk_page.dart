import 'package:flutter/material.dart';

import '../models/produk.dart';
import '../database/database_helper.dart';

class EditProdukPage extends StatefulWidget {
  final Produk produk;

  const EditProdukPage({super.key, required this.produk});

  @override
  State<EditProdukPage> createState() => _EditProdukPageState();
}

class _EditProdukPageState extends State<EditProdukPage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _namaController;
  late TextEditingController _hargaController;
  late TextEditingController _stokController;
  late TextEditingController _gambarController;
  late TextEditingController _diskonController;

  late String _kategoriTerpilih;

  bool _sedangMenyimpan = false;

  @override
  void initState() {
    super.initState();

    final produk = widget.produk;

    _namaController = TextEditingController(text: produk.nama);
    _hargaController = TextEditingController(
      text: produk.harga.toStringAsFixed(0),
    );
    _stokController = TextEditingController(text: produk.stok.toString());
    _gambarController = TextEditingController(text: produk.gambarUrl);
    _diskonController = TextEditingController(
      text: produk.diskonPersen.toString(),
    );

    const kategori = ['Buku', 'Alat Tulis', 'Perlengkapan'];

    _kategoriTerpilih = kategori.contains(produk.kategori)
        ? produk.kategori
        : 'Perlengkapan';
  }

  @override
  void dispose() {
    _namaController.dispose();
    _hargaController.dispose();
    _stokController.dispose();
    _gambarController.dispose();
    _diskonController.dispose();

    super.dispose();
  }

  // Menyimpan perubahan produk
  Future<void> _simpanPerubahan() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _sedangMenyimpan = true;
    });

    try {
      final hasil = await DatabaseHelper.instance.ubahProduk(
        id: widget.produk.id,
        nama: _namaController.text.trim(),
        kategori: _kategoriTerpilih,
        harga: double.parse(_hargaController.text.trim().replaceAll(',', '.')),
        stok: int.parse(_stokController.text.trim()),
        gambarUrl: _gambarController.text.trim().isEmpty
            ? null
            : _gambarController.text.trim(),
        diskonPersen: int.parse(_diskonController.text.trim()),
      );

      if (!mounted) return;

      if (hasil > 0) {
        Navigator.pop(context, true);
      } else {
        setState(() {
          _sedangMenyimpan = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Produk tidak ditemukan.')),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _sedangMenyimpan = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memperbarui produk: $e')));
    }
  }

  // Menghapus produk dengan konfirmasi
  Future<void> _hapusProduk() async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Produk?'),
          content: Text(
            'Apakah kamu yakin ingin menghapus '
            '"${widget.produk.nama}" dari katalog ATK Mart?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Ya, Hapus'),
            ),
          ],
        );
      },
    );

    if (konfirmasi != true || !mounted) return;

    setState(() {
      _sedangMenyimpan = true;
    });

    try {
      final hasil = await DatabaseHelper.instance.hapusProduk(widget.produk.id);

      if (!mounted) return;

      if (hasil > 0) {
        Navigator.pop(context, true);
      } else {
        setState(() {
          _sedangMenyimpan = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Produk tidak ditemukan atau sudah dihapus.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _sedangMenyimpan = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menghapus produk: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),

      appBar: AppBar(
        title: const Text(
          'Edit Produk',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF173B73),
        iconTheme: const IconThemeData(color: Colors.white),
      ),

      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),

          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),

            child: Card(
              elevation: 2,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),

              child: Padding(
                padding: const EdgeInsets.all(22),

                child: Form(
                  key: _formKey,

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Informasi Barang',
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF173B73),
                        ),
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        'Ubah informasi produk ATK Mart.',
                        style: TextStyle(fontSize: 14, color: Colors.black54),
                      ),

                      const SizedBox(height: 25),

                      // Nama produk
                      TextFormField(
                        controller: _namaController,
                        decoration: const InputDecoration(
                          labelText: 'Nama Barang',
                          prefixIcon: Icon(Icons.inventory_2_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Nama barang wajib diisi';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      // Kategori produk
                      DropdownButtonFormField<String>(
                        initialValue: _kategoriTerpilih,
                        decoration: const InputDecoration(
                          labelText: 'Kategori Barang',
                          prefixIcon: Icon(Icons.category_outlined),
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'Buku', child: Text('Buku')),
                          DropdownMenuItem(
                            value: 'Alat Tulis',
                            child: Text('Alat Tulis'),
                          ),
                          DropdownMenuItem(
                            value: 'Perlengkapan',
                            child: Text('Perlengkapan'),
                          ),
                        ],
                        onChanged: _sedangMenyimpan
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() {
                                    _kategoriTerpilih = value;
                                  });
                                }
                              },
                      ),

                      const SizedBox(height: 16),

                      // Harga produk
                      TextFormField(
                        controller: _hargaController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Harga Barang (Rp)',
                          prefixIcon: Icon(Icons.payments_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final harga = double.tryParse(
                            (value ?? '').trim().replaceAll(',', '.'),
                          );

                          if (harga == null || harga < 0) {
                            return 'Masukkan harga yang valid';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      // Stok produk
                      TextFormField(
                        controller: _stokController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Jumlah Stok',
                          prefixIcon: Icon(Icons.warehouse_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final stok = int.tryParse(value ?? '');

                          if (stok == null || stok < 0) {
                            return 'Masukkan jumlah stok yang valid';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      // Diskon produk
                      TextFormField(
                        controller: _diskonController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Diskon (%)',
                          prefixIcon: Icon(Icons.discount_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final diskon = int.tryParse(value ?? '');

                          if (diskon == null || diskon < 0 || diskon > 100) {
                            return 'Diskon harus antara 0 sampai 100';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      // URL gambar
                      TextFormField(
                        controller: _gambarController,
                        decoration: const InputDecoration(
                          labelText: 'URL Gambar (Opsional)',
                          prefixIcon: Icon(Icons.image_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 25),

                      // Tombol simpan perubahan
                      SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: _sedangMenyimpan ? null : _simpanPerubahan,

                          icon: _sedangMenyimpan
                              ? const SizedBox(
                                  width: 19,
                                  height: 19,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),

                          label: Text(
                            _sedangMenyimpan
                                ? 'Memproses...'
                                : 'Simpan Perubahan',
                          ),

                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF173B73),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Tombol hapus produk
                      SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: _sedangMenyimpan ? null : _hapusProduk,

                          icon: const Icon(Icons.delete_outline),

                          label: const Text('Hapus Produk'),

                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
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
